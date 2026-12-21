import 'package:shared_preferences/shared_preferences.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';

import '../../../nucleo/api/api_client.dart';
import '../../../nucleo/api/api_excepcion.dart';
import '../../../nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import '../../../nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion;
import '../../../nucleo/auth/dispositivo_store.dart';
import '../../../nucleo/auth/token_store.dart';
import '../../../nucleo/legal/data/legal_red.dart';
import '../domain/acceso_repositorio.dart';

/// Si la persona ya vio la presentación inicial. Es una preferencia de la
/// interfaz, no un dato de la cuenta: vive en el dispositivo.
abstract interface class OnboardingStore {
  Future<bool> visto();
  Future<void> marcar();
}

class OnboardingStoreLocal implements OnboardingStore {
  OnboardingStoreLocal([Future<SharedPreferences>? preferencias])
    : _preferencias = preferencias ?? SharedPreferences.getInstance();

  final Future<SharedPreferences> _preferencias;
  static const _clave = 'cliente_onboarding_visto';

  @override
  Future<bool> visto() async => (await _preferencias).getBool(_clave) ?? false;

  @override
  Future<void> marcar() async => (await _preferencias).setBool(_clave, true);
}

/// Acceso del cliente contra la API, solo con el celular verificado
/// por código (ADR 0045): `POST /api/sesion/por-celular`,
/// `POST /api/clientes/registro-por-celular` y `DELETE /api/auth/token`.
///
/// El token vive solo en almacenamiento seguro ([TokenStore]). Una cuenta que
/// no es de cliente no entra: se revoca el token recién emitido.
class AccesoRed implements AccesoRepositorio {
  AccesoRed({
    required ApiClient api,
    required TokenStore tokenStore,
    required DispositivoStore dispositivoStore,
    required OnboardingStore onboarding,
    void Function()? alCerrarSesion,
    Future<void> Function()? retirarPush,
  }) : _api = api,
       _tokenStore = tokenStore,
       _dispositivo = dispositivoStore,
       _onboarding = onboarding,
       _alCerrarSesion = alCerrarSesion,
       _retirarPush = retirarPush;

  final ApiClient _api;
  final TokenStore _tokenStore;
  final DispositivoStore _dispositivo;
  final OnboardingStore _onboarding;

  /// Limpia lo que la app guardó en memoria de esta cuenta.
  final void Function()? _alCerrarSesion;

  /// Retira el token de push del servidor. Va antes de borrar el token de
  /// sesión, porque la baja va autenticada (ADR 0020).
  final Future<void> Function()? _retirarPush;

  static const rolCliente = 'cliente';

  @override
  Future<bool> onboardingVisto() => _onboarding.visto();

  @override
  Future<void> marcarOnboardingVisto() => _onboarding.marcar();

  @override
  Future<SesionCliente?> sesionActual() async {
    if (await _tokenStore.leerToken() == null) return null;
    try {
      return await _sesionDelToken();
    } on ApiExcepcionServidor catch (e) {
      if (_esCuentaEnEliminacion(e)) {
        // La sesión sigue viva pero restringida: solo ve el estado de la
        // eliminación, la cancela o cierra sesión.
        return const SesionCliente(
          nombre: '',
          usuario: '',
          enEliminacion: true,
        );
      }
      if (e.codigo == 401 || e.codigo == 403) {
        // Token vencido, revocado o de otro rol: se descarta.
        await _tokenStore.borrarToken();
        return null;
      }
      rethrow;
    }
  }

  static bool _esCuentaEnEliminacion(ApiExcepcionServidor e) =>
      e.codigo == 403 &&
      e.cuerpo is Map &&
      (e.cuerpo as Map)['codigo'] == 'cuenta_en_eliminacion';

  Future<SesionCliente> _sesionDelToken() async {
    final sesion = (await _api.get('/api/auth/sesion')).data as Map;
    final ficha = (await _api.get('/api/clientes/mi')).data as Map;
    final usuario = sesion['usuario'] as Map;
    final cliente = ficha['cliente'] as Map;
    return SesionCliente(
      nombre: '${usuario['name']}',
      usuario: (usuario['username'] as String?) ?? '',
      empresa: cliente['tipo'] == 'empresa'
          ? '${cliente['razon_social']}'
          : null,
      telefono: cliente['telefono'] as String?,
    );
  }

  @override
  Future<RegistroClienteResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    final Map<String, dynamic> cuerpo;
    try {
      final uuid = await _dispositivo.obtenerUuidDispositivo();
      final r = await _api.post(
        '/api/clientes/registro-por-celular',
        data: {
          'token_de_verificacion': datos.token.valor,
          'nombre': datos.nombre.trim(),
          'apellido': datos.apellido.trim(),
          if (datos.telefono != null) 'telefono': datos.telefono,
          if (datos.correo != null) 'correo': datos.correo,
          if (datos.cedula != null)
            'documento_identidad': {'tipo': 'ci', 'numero': datos.cedula},
          ...datos.aceptacion.aCuerpo(),
          'uuid_dispositivo': uuid,
          'nombre_dispositivo': 'AgroYa cliente',
        },
      );
      cuerpo = Map<String, dynamic>.from(r.data as Map);
    } on ApiExcepcionRed {
      throw const RegistroSinConexion();
    } on ApiExcepcionServidor catch (e) {
      final codigo = e.cuerpo is Map ? (e.cuerpo as Map)['codigo'] : null;
      throw switch (e.codigo) {
        409 when codigo == 'cuenta_ya_registrada' =>
          const RegistroCuentaYaRegistrada(),
        422 => _fallaDe422(e),
        429 => RegistroDemasiadosIntentos(
          esperaSegundos: e.reintentarEn?.inSeconds,
        ),
        503 when codigo == 'canal_no_disponible' =>
          const RegistroNoDisponible(),
        _ => const RegistroDesconocido(),
      };
    } on ApiExcepcionDesconocida {
      throw const RegistroDesconocido();
    } on Object {
      throw const RegistroDesconocido();
    }
    // La cuenta ya existe: el token se guarda solo en almacenamiento seguro.
    final token = cuerpo['token'];
    if (token is! String || token.isEmpty) {
      throw const RegistroDesconocido();
    }
    try {
      await _tokenStore.guardarToken(token);
    } on Object {
      throw const RegistroDesconocido();
    }
    final falta = cuerpo['falta'];
    return RegistroClienteResultado(
      sesion: await _sesionTrasRegistro(cuerpo),
      siguiente: [
        if (falta is List)
          for (final t in falta)
            switch (t) {
              'documento' => PasoPendienteRegistro.documento,
              'correo' => PasoPendienteRegistro.correo,
              _ => PasoPendienteRegistro.desconocido,
            },
      ],
    );
  }

  static RegistroConCelularFalla _fallaDe422(ApiExcepcionServidor e) {
    final vigentes = MapeoLegal.desactualizada(e.cuerpo);
    if (vigentes != null) return RegistroVersionLegalDesactualizada(vigentes);
    final codigo = e.cuerpo is Map ? (e.cuerpo as Map)['codigo'] : null;
    if (codigo == 'token_de_verificacion_invalido') {
      return const RegistroTokenInvalido();
    }
    return const RegistroDesconocido();
  }

  /// Lee la sesión como el login; si falla, la arma con lo que trae el `201`
  /// (la cuenta ya existe y el token ya está guardado).
  Future<SesionCliente> _sesionTrasRegistro(Map<String, dynamic> cuerpo) async {
    try {
      return await _sesionDelToken();
    } on ApiExcepcionServidor catch (e) {
      if (e.codigo == 401 || e.codigo == 403) {
        // El servidor rechazó el token recién emitido: no sirve.
        await _tokenStore.borrarToken();
        throw const RegistroDesconocido();
      }
      return _sesionDelCuerpo(cuerpo);
    } on ApiExcepcion {
      return _sesionDelCuerpo(cuerpo);
    }
  }

  static SesionCliente _sesionDelCuerpo(Map<String, dynamic> cuerpo) {
    final usuario = (cuerpo['usuario'] as Map?) ?? const {};
    final cliente = (cuerpo['cliente'] as Map?) ?? const {};
    return SesionCliente(
      nombre: '${usuario['name'] ?? ''}',
      usuario: (usuario['username'] as String?) ?? '',
      telefono: cliente['telefono'] as String?,
    );
  }

  @override
  Future<EntradaConCelularResultado<SesionCliente>> entrarConCelular(
    TokenDeVerificacion token,
  ) async {
    EntradaConCelularFallida<SesionCliente> fallida(
      MotivoFallaEntradaConCelular motivo, {
      int? esperaSegundos,
    }) => EntradaConCelularFallida(motivo, esperaSegundos: esperaSegundos);

    final Map<String, dynamic> cuerpo;
    try {
      final uuid = await _dispositivo.obtenerUuidDispositivo();
      final r = await _pedirSesionPorCelular(token, uuid);
      if (r == null) return const EntradaConCelularSinCuenta();
      cuerpo = r;
    } on _EntradaFallida catch (f) {
      return fallida(f.motivo, esperaSegundos: f.esperaSegundos);
    } on Object {
      return fallida(MotivoFallaEntradaConCelular.desconocido);
    }
    final emitido = cuerpo['token'];
    if (emitido is! String || emitido.isEmpty) {
      return fallida(MotivoFallaEntradaConCelular.desconocido);
    }
    try {
      await _tokenStore.guardarToken(emitido);
    } on Object {
      return fallida(MotivoFallaEntradaConCelular.desconocido);
    }
    if ((cuerpo['rol'] as Map?)?['name'] != rolCliente) {
      // Una cuenta que no es de cliente no entra: se revoca el token.
      await _descartarToken();
      return fallida(MotivoFallaEntradaConCelular.cuentaAjena);
    }
    final falta = cuerpo['falta'];
    final SesionCliente sesion;
    try {
      sesion = await _sesionTrasEntrada(cuerpo);
    } on _EntradaFallida catch (f) {
      return fallida(f.motivo);
    }
    return EntradaConCelularAbierta(
      sesion: sesion,
      falta: [
        if (falta is List)
          for (final t in falta)
            if (t is String) t,
      ],
    );
  }

  /// `POST /api/sesion/por-celular`. Devuelve `null` con `404 sin_cuenta`.
  /// Con varios roles repite con el de cliente.
  Future<Map<String, dynamic>?> _pedirSesionPorCelular(
    TokenDeVerificacion token,
    String uuid, {
    int? rolId,
  }) async {
    try {
      final r = await _api.post(
        '/api/sesion/por-celular',
        data: {
          'token_de_verificacion': token.valor,
          'app': 'cliente',
          'uuid_dispositivo': uuid,
          'nombre_dispositivo': 'AgroYa cliente',
          'role_id': ?rolId,
        },
      );
      return Map<String, dynamic>.from(r.data as Map);
    } on ApiExcepcionRed {
      throw const _EntradaFallida(MotivoFallaEntradaConCelular.sinConexion);
    } on ApiExcepcionServidor catch (e) {
      final cuerpo = e.cuerpo is Map ? e.cuerpo as Map : const {};
      final codigo = cuerpo['codigo'];
      if (e.codigo == 404 && codigo == 'sin_cuenta') return null;
      if (e.codigo == 409 &&
          codigo == 'rol_dispositivo_requerido' &&
          rolId == null) {
        final roles = cuerpo['roles'];
        final cliente = roles is List
            ? roles.whereType<Map>().where((r) => r['name'] == rolCliente)
            : const <Map>[];
        if (cliente.isNotEmpty && cliente.first['id'] is int) {
          return _pedirSesionPorCelular(
            token,
            uuid,
            rolId: cliente.first['id'] as int,
          );
        }
      }
      throw _EntradaFallida(
        motivoDeEntradaConCelular(e.codigo, codigo),
        esperaSegundos: e.codigo == 429 ? e.reintentarEn?.inSeconds : null,
      );
    }
  }

  /// Lee la sesión como el login; si falla la lectura, la arma con lo que
  /// trae el `200`. Una cuenta en eliminación entra restringida.
  Future<SesionCliente> _sesionTrasEntrada(Map<String, dynamic> cuerpo) async {
    try {
      return await _sesionDelToken();
    } on ApiExcepcionServidor catch (e) {
      if (_esCuentaEnEliminacion(e)) {
        final usuario = (cuerpo['usuario'] as Map?) ?? const {};
        return SesionCliente(
          nombre: '${usuario['name'] ?? ''}',
          usuario: (usuario['username'] as String?) ?? '',
          enEliminacion: true,
        );
      }
      if (e.codigo == 401 || e.codigo == 403) {
        // El servidor rechazó el token recién emitido: no sirve.
        await _tokenStore.borrarToken();
        throw const _EntradaFallida(MotivoFallaEntradaConCelular.desconocido);
      }
      return _sesionDelCuerpo(cuerpo);
    } on ApiExcepcion {
      return _sesionDelCuerpo(cuerpo);
    }
  }

  @override
  Future<void> cerrarSesion() async {
    try {
      await _descartarToken();
    } finally {
      _alCerrarSesion?.call();
    }
  }

  /// Revoca el dispositivo en el servidor (si hay red) y borra el token
  /// local pase lo que pase.
  Future<void> _descartarToken() async {
    try {
      // El token de push se retira mientras la sesión aún vale. Si falla
      // (sin red), queda guardado para reintentar y la sesión se cierra igual.
      try {
        await _retirarPush?.call();
      } on Object {
        // Nada que hacer aquí: cerrar sesión no depende del push.
      }
      await _api.delete('/api/auth/token');
    } on ApiExcepcion {
      // Sin red o ya revocado: el token local se borra igual.
    } finally {
      await _tokenStore.borrarToken();
    }
  }
}

/// Falla interna de la entrada con celular; sale como
/// [EntradaConCelularFallida].
class _EntradaFallida implements Exception {
  const _EntradaFallida(this.motivo, {this.esperaSegundos});

  final MotivoFallaEntradaConCelular motivo;
  final int? esperaSegundos;
}
