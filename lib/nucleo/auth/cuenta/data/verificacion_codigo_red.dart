import 'package:dio/dio.dart' show Response;

import '../../../api/api_client.dart';
import '../../../api/api_excepcion.dart';
import '../domain/verificacion_codigo.dart';

/// Verificación del celular o del correo por código contra la API
/// (`/api/verificacion-celular/*`, ADR 0045 y 0049). Son llamadas públicas y en
/// línea: no exigen sesión y no se encolan nada (ADR 0016).
///
/// El código y el token de verificación solo viajan en el cuerpo: no se
/// guardan, no se escriben en logs y no aparecen en ninguna excepción.
class VerificacionCodigoRed implements VerificacionCodigoRepositorio {
  VerificacionCodigoRed({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// Espera cuando un `429` llega sin cabecera `Retry-After` utilizable.
  static const esperaPorDefecto = Duration(seconds: 30);

  @override
  Future<VerificacionIniciada> iniciar({
    required String telefono,
    required AppCuenta app,
  }) async {
    final c = await _llamar(
      () => _api.post(
        '/api/verificacion-celular/iniciar',
        // El servidor llama `proveedor` a la app del operador. El destino es
        // un celular (el código va por SMS) o un correo (ADR 0049); el canal
        // lo deduce el servidor del destino.
        data: {
          if (esCorreoDestino(telefono))
            'correo': telefono.trim()
          else
            'telefono': telefono.trim(),
          'app': app.codigo,
        },
      ),
    );
    // `modo: firebase` (SMS): el código lo enviará Firebase desde la app, que
    // llega en otro cambio; hasta entonces es como un canal no disponible.
    if (c['modo'] == 'firebase') throw const VerificacionCanalNoDisponible();
    final id = c['verificacion_id'];
    final expira = _fecha(c['expira_en']);
    final reenviar = _fecha(c['reenviar_en']);
    if (id is! String || id.isEmpty || expira == null || reenviar == null) {
      throw const VerificacionErrorDesconocido();
    }
    return VerificacionIniciada(
      verificacionId: id,
      expiraEn: expira,
      reenviarEn: reenviar,
    );
  }

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) async {
    final c = await _llamar(
      () => _api.post(
        '/api/verificacion-celular/confirmar',
        data: {'verificacion_id': verificacionId, 'codigo': codigo.trim()},
      ),
    );
    final token = c['token_de_verificacion'];
    if (token is! String || token.isEmpty) {
      throw const VerificacionErrorDesconocido();
    }
    return TokenDeVerificacion(token);
  }

  /// Reenviar es volver a iniciar con el mismo teléfono y app; el servidor
  /// ignora el id anterior y decide si ya toca.
  @override
  Future<VerificacionIniciada> reenviar({
    required String verificacionId,
    required String telefono,
    required AppCuenta app,
  }) => iniciar(telefono: telefono, app: app);

  static DateTime? _fecha(Object? valor) =>
      valor is String ? DateTime.tryParse(valor) : null;

  Future<Map<String, dynamic>> _llamar(
    Future<Response<dynamic>> Function() llamada,
  ) async {
    try {
      final datos = (await llamada()).data;
      if (datos is Map) return Map<String, dynamic>.from(datos);
      throw const VerificacionErrorDesconocido();
    } on ApiExcepcionRed {
      throw const VerificacionSinConexion();
    } on ApiExcepcionDesconocida {
      throw const VerificacionErrorDesconocido();
    } on ApiExcepcionServidor catch (e) {
      throw _traducir(e);
    }
  }

  static VerificacionCodigoFalla _traducir(ApiExcepcionServidor e) {
    final cuerpo = e.cuerpo;
    final codigo = cuerpo is Map ? cuerpo['codigo'] : null;
    switch (e.codigo) {
      case 422 when codigo == 'codigo_invalido':
        return const VerificacionCodigoInvalido();
      case 429:
        return VerificacionDemasiadosIntentos(
          e.reintentarEn ?? esperaPorDefecto,
        );
      case 503 when codigo == 'canal_no_disponible':
        return const VerificacionCanalNoDisponible();
      default:
        return const VerificacionErrorDesconocido();
    }
  }
}
