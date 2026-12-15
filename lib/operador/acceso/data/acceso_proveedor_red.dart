import 'package:dio/dio.dart';

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/dispositivo_store.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:agroya/nucleo/legal/data/legal_red.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// Acceso contra la API: `POST /api/auth/token` (usuario y contraseña, nunca
/// correo), `GET /api/auth/sesion`, `POST /api/proveedores/registro` y
/// `DELETE /api/auth/token`.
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

  static const _cuentaAjena =
      'Esta cuenta no es de esta app. Usa la app de AgroYa que le corresponde.';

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

  /// El texto del servidor para `tipo_de_cuenta_incorrecto` («Esta cuenta es
  /// de cliente: ingresa en la app Agrocom»); si no viene, el genérico.
  static String _mensajeCuentaAjena(Object? cuerpo) {
    if (cuerpo is Map && cuerpo['message'] is String) {
      final m = (cuerpo['message'] as String).trim();
      if (m.isNotEmpty) return m;
    }
    return _cuentaAjena;
  }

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
  Future<SesionProveedor> iniciarSesion({
    required String usuario,
    required String contrasena,
  }) async {
    final uuid = await _dispositivo.obtenerUuidDispositivo();
    final cuerpo = await _pedirToken(usuario.trim(), contrasena, uuid);
    final sesion = _desdeSesion(cuerpo);
    // Una cuenta en eliminación entra con el rol que ya tenía (el token se
    // emite igual); el servidor restringe todo lo demás con `403`.
    if (!rolesPreferidos.contains(sesion.rol)) {
      await _descartarToken();
      throw const AccesoProveedorExcepcion(
        MotivoFalloAcceso.cuentaAjena,
        mensaje: _cuentaAjena,
      );
    }
    await _tokenStore.guardarToken('${cuerpo['token']}');
    return await _enEliminacion()
        ? _restringida(sesion.nombre, sesion.usuario, sesion.rol)
        : sesion;
  }

  Future<Map<String, dynamic>> _pedirToken(
    String usuario,
    String contrasena,
    String uuid, {
    int? rolId,
  }) async {
    try {
      final r = await _api.post(
        '/api/auth/token',
        data: {
          'username': usuario,
          'password': contrasena,
          'uuid_dispositivo': uuid,
          'nombre_dispositivo': nombreDispositivo,
          'app': 'operador',
          'role_id': ?rolId,
        },
      );
      return Map<String, dynamic>.from(r.data as Map);
    } on ApiExcepcionRed {
      throw const AccesoProveedorExcepcion(MotivoFalloAcceso.sinConexion);
    } on ApiExcepcionServidor catch (e) {
      if (e.codigo == 409 && rolId == null) {
        final roles = e.cuerpo is Map ? (e.cuerpo as Map)['roles'] : null;
        final vivos = roles is List
            ? [
                for (final r in roles)
                  if (r is Map) Map<String, dynamic>.from(r),
              ]
            : const <Map<String, dynamic>>[];
        for (final preferido in rolesPreferidos) {
          for (final r in vivos) {
            if (r['name'] == preferido) {
              return _pedirToken(
                usuario,
                contrasena,
                uuid,
                rolId: r['id'] as int,
              );
            }
          }
        }
        throw const AccesoProveedorExcepcion(
          MotivoFalloAcceso.cuentaAjena,
          mensaje: _cuentaAjena,
        );
      }
      throw switch (e.codigo) {
        401 || 422 => const AccesoProveedorExcepcion(
          MotivoFalloAcceso.credencialesInvalidas,
        ),
        429 => AccesoProveedorExcepcion(
          MotivoFalloAcceso.demasiadosIntentos,
          esperaSegundos: e.reintentarEn?.inSeconds,
        ),
        403 => AccesoProveedorExcepcion(
          MotivoFalloAcceso.cuentaAjena,
          mensaje: _mensajeCuentaAjena(e.cuerpo),
        ),
        _ => const AccesoProveedorExcepcion(MotivoFalloAcceso.desconocido),
      };
    } on ApiExcepcionDesconocida {
      throw const AccesoProveedorExcepcion(MotivoFalloAcceso.desconocido);
    }
  }

  @override
  Future<void> registrar(DatosPersona d) async {
    try {
      await _api.post(
        '/api/proveedores/registro',
        data: {
          'tipo': 'independiente',
          'nombre': d.nombreCompleto,
          'username': d.usuario.trim(),
          'password': d.contrasena,
          'telefono': d.telefono.trim(),
          'razon_social': d.razonSocial?.trim().isNotEmpty == true
              ? d.razonSocial!.trim()
              : d.nombreCompleto,
          'nombres': d.nombres.trim(),
          'apellidos': d.apellidos.trim(),
          'documento_identidad': d.documentoIdentidad.trim(),
          'documento_fiscal': d.documentoFiscal?.trim().isNotEmpty == true
              ? d.documentoFiscal!.trim()
              : d.documentoIdentidad.trim(),
          'email': d.correo.trim(),
          'token_de_verificacion': ?d.tokenDeVerificacion,
          ...d.aceptacion.aCuerpo(),
        },
      );
    } on ApiExcepcionRed {
      throw const AccesoProveedorExcepcion(MotivoFalloAcceso.sinConexion);
    } on ApiExcepcionServidor catch (e) {
      if (e.codigo == 409 &&
          e.cuerpo is Map &&
          (e.cuerpo as Map)['codigo'] == 'cuenta_ya_registrada') {
        throw AccesoProveedorExcepcion(
          MotivoFalloAcceso.cuentaYaRegistrada,
          tipoCuenta: (e.cuerpo as Map)['tipo_cuenta'] as String?,
        );
      }
      if (e.codigo == 422) {
        // Los términos o la privacidad cambiaron: no se creó nada y vienen
        // las vigentes para aceptarlas de nuevo.
        final vigentes = MapeoLegal.desactualizada(e.cuerpo);
        if (vigentes != null) throw VersionLegalDesactualizada(vigentes);
        final codigo = e.cuerpo is Map ? (e.cuerpo as Map)['codigo'] : null;
        if (codigo == 'token_de_verificacion_invalido' ||
            codigo == 'verificacion_de_telefono_requerida') {
          throw const AccesoProveedorExcepcion(
            MotivoFalloAcceso.verificacionDeTelefono,
          );
        }
        throw AccesoProveedorExcepcion(
          MotivoFalloAcceso.validacion,
          mensaje: MarketplaceHttp.mensajeDeServidor(422, e.cuerpo),
          porCampo: MarketplaceHttp.erroresPorCampo(e.cuerpo),
        );
      }
      if (e.codigo == 429) {
        throw AccesoProveedorExcepcion(
          MotivoFalloAcceso.demasiadosIntentos,
          esperaSegundos: e.reintentarEn?.inSeconds,
          mensaje:
              'Hiciste demasiados intentos de registro desde esta red. '
              'Espera un rato.',
        );
      }
      throw const AccesoProveedorExcepcion(MotivoFalloAcceso.desconocido);
    } on ApiExcepcionDesconocida {
      throw const AccesoProveedorExcepcion(MotivoFalloAcceso.desconocido);
    }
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
