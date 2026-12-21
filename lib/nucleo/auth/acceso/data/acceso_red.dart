import 'package:dio/dio.dart';

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/auth/acceso/data/onboarding_store.dart';
import 'package:agroya/nucleo/auth/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion;
import 'package:agroya/nucleo/auth/dispositivo_store.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:agroya/nucleo/legal/data/legal_red.dart';

/// Acceso contra la API, común a las dos apps (ADR 0060, fase 1b), solo con
/// el contacto verificado por código (ADR 0045): `POST
/// /api/sesion/por-celular`, `GET /api/auth/sesion`, el registro de la app
/// ([rutaRegistro]) y `DELETE /api/auth/token`.
///
/// Cada app la extiende con su mapeo de sesión ([sesionDelCuerpo],
/// [completarSesion], [restringida]) y de lo que sigue tras el registro
/// ([siguientePaso]); el resto (fallas, token, roles, cuenta en eliminación,
/// cierre) es uno solo. El token vive solo en almacenamiento seguro
/// ([TokenStore]). Una cuenta con un rol que no es de esta app no entra: se
/// revoca el token recién emitido.
abstract class AccesoRed<S extends SesionDeAcceso, P>
    implements AccesoRepositorio<S, P> {
  AccesoRed({
    required this.api,
    required TokenStore tokenStore,
    required DispositivoStore dispositivoStore,
    required OnboardingStore onboarding,
    required this.rutaRegistro,
    required this.app,
    required this.nombreDispositivo,
    required this.rolesPreferidos,
    void Function()? alCerrarSesion,
    Future<void> Function()? retirarPush,
  }) : _tokenStore = tokenStore,
       _dispositivo = dispositivoStore,
       _onboarding = onboarding,
       _alCerrarSesion = alCerrarSesion,
       _retirarPush = retirarPush;

  /// Para que el mapeo de cada app lea lo que le falte de la sesión.
  final ApiClient api;
  final TokenStore _tokenStore;
  final DispositivoStore _dispositivo;
  final OnboardingStore _onboarding;

  /// `POST` que crea la cuenta de esta app con el contacto verificado.
  final String rutaRegistro;

  /// `app` de `POST /api/sesion/por-celular` (`cliente` o `proveedor`).
  final String app;
  final String nombreDispositivo;

  /// Roles con los que esta app puede operar, del preferido al último. Con
  /// varios roles (`409 rol_dispositivo_requerido`) se entra con el primero
  /// que tenga la cuenta.
  final List<String> rolesPreferidos;

  /// Limpia lo que la app guardó en memoria de esta cuenta.
  final void Function()? _alCerrarSesion;

  /// Retira el token de push del servidor. Va antes de borrar el token de
  /// sesión, porque la baja va autenticada (ADR 0020).
  final Future<void> Function()? _retirarPush;

  /// La sesión con lo que trae un cuerpo con `usuario` (y `rol`, y lo propio
  /// de la app): la respuesta de la entrada, del registro o de
  /// `GET /api/auth/sesion`. No lanza ante datos que falten.
  S sesionDelCuerpo(Map<String, dynamic> cuerpo);

  /// La sesión completa a partir de `GET /api/auth/sesion`: la app puede
  /// leer lo que le falte (por ejemplo, su ficha). Por defecto, solo el
  /// cuerpo.
  Future<S> completarSesion(Map<String, dynamic> sesion) async =>
      sesionDelCuerpo(sesion);

  /// La sesión restringida de una cuenta en eliminación, con lo que se sepa
  /// del [cuerpo] (puede venir vacío).
  S restringida(Map<String, dynamic> cuerpo);

  /// Lo que sigue tras el registro, según la respuesta del servidor.
  P siguientePaso(Map<String, dynamic> cuerpo);

  @override
  Future<bool> onboardingVisto() => _onboarding.visto();

  @override
  Future<void> marcarOnboardingVisto() => _onboarding.marcar();

  @override
  Future<S?> sesionActual() async {
    if (await _tokenStore.leerToken() == null) return null;
    var cuerpo = const <String, dynamic>{};
    try {
      cuerpo = await _leerSesion();
      final sesion = await completarSesion(cuerpo);
      return await _enEliminacion() ? restringida(cuerpo) : sesion;
    } on ApiExcepcionServidor catch (e) {
      if (_esCuentaEnEliminacion(e)) {
        // La sesión sigue viva pero restringida: solo ve el estado de la
        // eliminación, la cancela o cierra sesión.
        return restringida(cuerpo);
      }
      if (e.codigo == 401 || e.codigo == 403) {
        // Token vencido, revocado o de otro rol: se descarta.
        await _tokenStore.borrarToken();
        return null;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _leerSesion() async => Map<String, dynamic>.from(
    (await api.get('/api/auth/sesion')).data as Map,
  );

  /// `GET /api/cuenta/eliminacion` es una de las pocas rutas que una cuenta
  /// en eliminación puede usar: si hay una solicitud vigente, la sesión es
  /// restringida. Una falla (sin red, ruta ausente) cuenta como «no».
  Future<bool> _enEliminacion() async {
    try {
      final cuerpo = (await api.get('/api/cuenta/eliminacion')).data;
      final e = cuerpo is Map ? cuerpo['eliminacion'] : null;
      final estado = e is Map ? e['estado'] : null;
      return estado == 'solicitada' || estado == 'pospuesta';
    } on Object {
      return false;
    }
  }

  static bool _esCuentaEnEliminacion(ApiExcepcionServidor e) =>
      e.codigo == 403 &&
      e.cuerpo is Map &&
      (e.cuerpo as Map)['codigo'] == 'cuenta_en_eliminacion';

  static String? _rolDe(Map<String, dynamic> cuerpo) {
    final rol = cuerpo['rol'];
    return rol is Map && rol['name'] is String ? rol['name'] as String : null;
  }

  @override
  Future<RegistroConCelularResultado<S, P>> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    final Map<String, dynamic> cuerpo;
    try {
      final uuid = await _dispositivo.obtenerUuidDispositivo();
      final r = await api.post(
        rutaRegistro,
        data: {
          'token_de_verificacion': datos.token.valor,
          'nombre': datos.nombre.trim(),
          'apellido': datos.apellido.trim(),
          if (datos.telefono != null) 'telefono': datos.telefono,
          if (datos.correo != null) 'correo': datos.correo,
          if (datos.cedula != null)
            'documento_identidad': {'tipo': 'ci', 'numero': datos.cedula},
          if (datos.empresa != null) 'empresa': datos.empresa,
          ...datos.aceptacion.aCuerpo(),
          'uuid_dispositivo': uuid,
          'nombre_dispositivo': nombreDispositivo,
        },
      );
      cuerpo = Map<String, dynamic>.from(r.data as Map);
    } on ApiExcepcionRed {
      throw const RegistroSinConexion();
    } on ApiExcepcionServidor catch (e) {
      throw _fallaDeRegistro(e);
    } on Object {
      throw const RegistroDesconocido();
    }
    // La cuenta ya existe: el token se guarda solo en almacenamiento seguro.
    final token = cuerpo['token'];
    if (token is! String || token.isEmpty) {
      throw const RegistroDesconocido();
    }
    // Un rol que no es de esta app no abre sesión: no se guarda el token.
    final rol = _rolDe(cuerpo);
    if (rol != null && !rolesPreferidos.contains(rol)) {
      throw const RegistroDesconocido();
    }
    try {
      await _tokenStore.guardarToken(token);
    } on Object {
      throw const RegistroDesconocido();
    }
    final S sesion;
    try {
      sesion = await _sesionTrasAbrir(cuerpo);
    } on _TokenRechazado {
      throw const RegistroDesconocido();
    } on Object {
      throw const RegistroDesconocido();
    }
    return RegistroConCelularResultado(
      sesion: sesion,
      siguiente: siguientePaso(cuerpo),
    );
  }

  static RegistroConCelularFalla _fallaDeRegistro(ApiExcepcionServidor e) {
    final codigo = e.cuerpo is Map ? (e.cuerpo as Map)['codigo'] : null;
    switch (e.codigo) {
      case 409 when codigo == 'cuenta_ya_registrada':
        return const RegistroCuentaYaRegistrada();
      case 422:
        final vigentes = MapeoLegal.desactualizada(e.cuerpo);
        if (vigentes != null) {
          return RegistroVersionLegalDesactualizada(vigentes);
        }
        if (codigo == 'token_de_verificacion_invalido') {
          return const RegistroTokenInvalido();
        }
        return const RegistroDesconocido();
      case 429:
        return RegistroDemasiadosIntentos(
          esperaSegundos: e.reintentarEn?.inSeconds,
        );
      case 503 when codigo == 'canal_no_disponible':
        return const RegistroNoDisponible();
    }
    return const RegistroDesconocido();
  }

  /// La sesión recién abierta (entrada o registro): la lee como al abrir la
  /// app; si la lectura falla, la arma con lo que trae el [cuerpo] (la
  /// cuenta existe y el token ya está guardado). Una cuenta en eliminación
  /// entra restringida, también cuando la sesión sale del [cuerpo]. Si el servidor rechaza el token recién emitido, lo
  /// borra y lanza [_TokenRechazado].
  Future<S> _sesionTrasAbrir(Map<String, dynamic> cuerpo) async {
    S sesion;
    try {
      sesion = await completarSesion(await _leerSesion());
    } on ApiExcepcionServidor catch (e) {
      if (_esCuentaEnEliminacion(e)) return restringida(cuerpo);
      if (e.codigo == 401 || e.codigo == 403) {
        await _tokenStore.borrarToken();
        throw const _TokenRechazado();
      }
      sesion = sesionDelCuerpo(cuerpo);
    } on ApiExcepcion {
      sesion = sesionDelCuerpo(cuerpo);
    }
    // Aun con la sesión armada desde el [cuerpo], se pregunta por la
    // eliminación: una cuenta en sus 7 días de gracia entra restringida.
    return await _enEliminacion() ? restringida(cuerpo) : sesion;
  }

  @override
  Future<EntradaConCelularResultado<S>> entrarConCelular(
    TokenDeVerificacion token,
  ) async {
    EntradaConCelularFallida<S> fallida(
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
    if (!rolesPreferidos.contains(_rolDe(cuerpo))) {
      // Una cuenta que no es de esta app no entra: se revoca el token.
      await _descartarToken();
      return fallida(MotivoFallaEntradaConCelular.cuentaAjena);
    }
    final S sesion;
    try {
      sesion = await _sesionTrasAbrir(cuerpo);
    } on Object {
      return fallida(MotivoFallaEntradaConCelular.desconocido);
    }
    final falta = cuerpo['falta'];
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
  /// Con varios roles repite con el primero de [rolesPreferidos].
  Future<Map<String, dynamic>?> _pedirSesionPorCelular(
    TokenDeVerificacion token,
    String uuid, {
    int? rolId,
  }) async {
    try {
      final r = await api.post(
        '/api/sesion/por-celular',
        data: {
          'token_de_verificacion': token.valor,
          'app': app,
          'uuid_dispositivo': uuid,
          'nombre_dispositivo': nombreDispositivo,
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
        final vivos = roles is List ? roles.whereType<Map>() : const <Map>[];
        for (final preferido in rolesPreferidos) {
          for (final r in vivos) {
            if (r['name'] == preferido && r['id'] is int) {
              return _pedirSesionPorCelular(token, uuid, rolId: r['id'] as int);
            }
          }
        }
      }
      throw _EntradaFallida(
        motivoDeEntradaConCelular(e.codigo, codigo),
        esperaSegundos: e.codigo == 429 ? e.reintentarEn?.inSeconds : null,
      );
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
      await api.delete('/api/auth/token');
    } on ApiExcepcion {
      // Sin red o ya revocado: el token local se borra igual.
    } on DioException {
      // Ídem.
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

/// El servidor rechazó el token recién emitido: no sirve.
class _TokenRechazado implements Exception {
  const _TokenRechazado();
}
