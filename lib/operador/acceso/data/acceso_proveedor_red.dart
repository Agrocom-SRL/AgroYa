import 'package:dio/dio.dart';

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/dispositivo_store.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:agroya/nucleo/legal/data/legal_red.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// Acceso contra la API, solo con el celular verificado por código
/// (ADR 0045): `POST /api/sesion/por-celular`, `GET /api/auth/sesion`,
/// `POST /api/proveedores/registro-por-celular` y `DELETE /api/auth/token`.
///
/// Un usuario con varios roles (un independiente es `operador` y `proveedor`)
/// entra con el primero de [rolesPreferidos] que tenga: el flavor `operador`
/// prefiere `proveedor` (que además administra sus drones) y cae a `operador`;
/// el flavor `auxiliar` solo entra como `auxiliar`. El token vive solo en
/// almacenamiento seguro.
class AccesoProveedorRed implements AccesoProveedorRepositorio {
  AccesoProveedorRed({
    required ApiClient api,
    required TokenStore tokenStore,
    required DispositivoStore dispositivoStore,
    required this.rolesPreferidos,
    required this.nombreDispositivo,
    Future<void> Function()? retirarPush,
  }) : _api = api,
       _tokenStore = tokenStore,
       _dispositivo = dispositivoStore,
       _retirarPush = retirarPush;

  final ApiClient _api;
  final TokenStore _tokenStore;
  final DispositivoStore _dispositivo;

  /// Retira el token de push del servidor. Va antes de borrar el token de
  /// sesión, porque la baja va autenticada (ADR 0020).
  final Future<void> Function()? _retirarPush;

  /// Roles con los que este flavor puede operar, del preferido al último.
  final List<String> rolesPreferidos;
  final String nombreDispositivo;

  @override
  Future<SesionProveedor?> sesionActual() async {
    if (await _tokenStore.leerToken() == null) return null;
    try {
      final sesion = _desdeSesion(
        Map<String, dynamic>.from(
          (await _api.get('/api/auth/sesion')).data as Map,
        ),
      );
      return await _enEliminacion()
          ? _restringida(sesion.nombre, sesion.usuario, sesion.rol)
          : sesion;
    } on ApiExcepcionServidor catch (e) {
      if (_esCuentaEnEliminacion(e)) {
        // La sesión sigue viva pero restringida: solo ve el estado de la
        // eliminación, la cancela o cierra sesión.
        return _restringida('', '', '');
      }
      if (e.codigo == 401 || e.codigo == 403) {
        await _tokenStore.borrarToken();
        return null;
      }
      rethrow;
    }
  }

  static SesionProveedor _restringida(
    String nombre,
    String usuario,
    String rol,
  ) => SesionProveedor(
    nombre: nombre,
    usuario: usuario,
    rol: rol,
    enEliminacion: true,
  );

  /// `GET /api/cuenta/eliminacion` es una de las pocas rutas que una cuenta
  /// en eliminación puede usar: si hay una solicitud vigente, la sesión es
  /// restringida. Una falla (sin red, ruta ausente) cuenta como «no».
  Future<bool> _enEliminacion() async {
    try {
      final cuerpo = (await _api.get('/api/cuenta/eliminacion')).data;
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

  SesionProveedor _desdeSesion(Map<String, dynamic> cuerpo) {
    final usuario = Map<String, dynamic>.from(cuerpo['usuario'] as Map);
    final rol = Map<String, dynamic>.from(cuerpo['rol'] as Map);
    return SesionProveedor(
      nombre: '${usuario['name']}',
      usuario: usuario['username'] is String
          ? usuario['username'] as String
          : '',
      rol: '${rol['name']}',
    );
  }

  @override
  Future<RegistroConCelularResultado> registrarConCelular(
    DatosRegistroConCelular d,
  ) async {
    try {
      final uuid = await _dispositivo.obtenerUuidDispositivo();
      final r = await _api.post(
        '/api/proveedores/registro-por-celular',
        data: {
          'token_de_verificacion': d.token.valor,
          'nombre': d.nombre.trim(),
          'apellido': d.apellido.trim(),
          if (d.telefono != null) 'telefono': d.telefono,
          if (d.correo != null) 'correo': d.correo,
          'uuid_dispositivo': uuid,
          'nombre_dispositivo': nombreDispositivo,
          ...d.aceptacion.aCuerpo(),
        },
      );
      final cuerpo = Map<String, dynamic>.from(r.data as Map);
      final token = cuerpo['token'];
      if (token is! String || token.isEmpty) {
        throw const RegistroDesconocido();
      }
      final sesion = _desdeSesion(cuerpo);
      // Un rol que no es de esta app no abre sesión: no se guarda el token.
      if (!rolesPreferidos.contains(sesion.rol)) {
        throw const RegistroDesconocido();
      }
      await _tokenStore.guardarToken(token);
      return RegistroConCelularResultado(
        sesion: sesion,
        siguientePaso: SiguientePasoProveedor.deCodigo(
          cuerpo['siguiente_paso'],
        ),
      );
    } on RegistroConCelularFalla {
      rethrow;
    } on ApiExcepcionRed {
      throw const RegistroSinConexion();
    } on ApiExcepcionServidor catch (e) {
      final codigo = e.cuerpo is Map ? (e.cuerpo as Map)['codigo'] : null;
      if (e.codigo == 409 && codigo == 'cuenta_ya_registrada') {
        throw const RegistroCuentaYaRegistrada();
      }
      if (e.codigo == 422) {
        final vigentes = MapeoLegal.desactualizada(e.cuerpo);
        if (vigentes != null) {
          throw RegistroVersionLegalDesactualizada(vigentes);
        }
        if (codigo == 'token_de_verificacion_invalido') {
          throw const RegistroTokenInvalido();
        }
      }
      if (e.codigo == 429) {
        throw RegistroDemasiadosIntentos(
          esperaSegundos: e.reintentarEn?.inSeconds,
        );
      }
      if (e.codigo == 503 && codigo == 'canal_no_disponible') {
        throw const RegistroNoDisponible();
      }
      throw const RegistroDesconocido();
    } on Object {
      // Respuesta mal formada o fallo del almacenamiento seguro.
      throw const RegistroDesconocido();
    }
  }

  @override
  Future<EntradaConCelularResultado<SesionProveedor>> entrarConCelular(
    TokenDeVerificacion token,
  ) async {
    EntradaConCelularFallida<SesionProveedor> fallida(
      MotivoFallaEntradaConCelular motivo, {
      int? esperaSegundos,
    }) => EntradaConCelularFallida(motivo, esperaSegundos: esperaSegundos);

    final Map<String, dynamic> cuerpo;
    final SesionProveedor sesion;
    try {
      final uuid = await _dispositivo.obtenerUuidDispositivo();
      final r = await _pedirSesionPorCelular(token, uuid);
      if (r == null) return const EntradaConCelularSinCuenta();
      cuerpo = r;
      sesion = _desdeSesion(cuerpo);
    } on _EntradaFallida catch (f) {
      return fallida(f.motivo, esperaSegundos: f.esperaSegundos);
    } on Object {
      return fallida(MotivoFallaEntradaConCelular.desconocido);
    }
    final emitido = cuerpo['token'];
    if (emitido is! String || emitido.isEmpty) {
      return fallida(MotivoFallaEntradaConCelular.desconocido);
    }
    // Un rol que no es de esta app no abre sesión: no se guarda el token.
    if (!rolesPreferidos.contains(sesion.rol)) {
      return fallida(MotivoFallaEntradaConCelular.cuentaAjena);
    }
    try {
      await _tokenStore.guardarToken(emitido);
    } on Object {
      return fallida(MotivoFallaEntradaConCelular.desconocido);
    }
    final falta = cuerpo['falta'];
    return EntradaConCelularAbierta(
      sesion: await _enEliminacion()
          ? _restringida(sesion.nombre, sesion.usuario, sesion.rol)
          : sesion,
      falta: [
        if (falta is List)
          for (final t in falta)
            if (t is String) t,
      ],
    );
  }

  /// `POST /api/sesion/por-celular`. Devuelve `null` con `404 sin_cuenta`.
  /// Con varios roles repite con el primero de [rolesPreferidos], como el
  /// login.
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
          'app': 'proveedor',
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
    await _descartarToken();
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

/// Alta de drones y de sus fotos (`POST /api/proveedores/drones` y
/// `/{id}/fotos`).
class RegistroDronesRed implements RegistroDronesRepositorio {
  RegistroDronesRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<int> registrarDron(DatosDron d) async {
    final cuerpo = await _http.enviar(
      '/api/proveedores/drones',
      datos: {
        'marca': d.marca.trim(),
        'modelo': d.modelo.trim(),
        'numero_serie': d.numeroSerie.trim(),
        'anio': ?d.anio,
        'capacidad_tanque_l': d.capacidadTanqueL.toString(),
        'ancho_pasada_m': d.anchoPasadaM.toString(),
      },
    );
    return (Map<String, dynamic>.from(cuerpo['dron'] as Map))['id'] as int;
  }

  @override
  Future<void> subirFoto(int dronId, FotoDronLista foto) async {
    await _http.subir(
      '/api/proveedores/drones/$dronId/fotos',
      campos: {'tipo': foto.tipo.codigo},
      campoArchivo: 'archivo',
      bytes: foto.bytes,
      nombreArchivo: '${foto.tipo.codigo}.jpg',
    );
  }
}
