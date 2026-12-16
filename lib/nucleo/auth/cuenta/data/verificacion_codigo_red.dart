import 'package:dio/dio.dart' show Response;

import '../../../api/api_client.dart';
import '../../../api/api_excepcion.dart';
import '../domain/verificacion_codigo.dart';
import '../domain/verificador_sms.dart';

/// Verificación del celular o del correo por código contra la API
/// (`/api/verificacion-celular/*`, ADR 0045 y 0049). Son llamadas públicas y en
/// línea: no exigen sesión y no se encolan nada (ADR 0016).
///
/// El código y el token de verificación solo viajan en el cuerpo: no se
/// guardan, no se escriben en logs y no aparecen en ninguna excepción.
///
/// Con `modo: firebase` (SMS) el código lo envía [sms] desde la app y el ID
/// token de Firebase se canjea en `/api/verificacion-celular/firebase`
/// (ADR 0050). Sin [sms] el SMS es un canal no disponible.
class VerificacionCodigoRed implements VerificacionCodigoRepositorio {
  VerificacionCodigoRed({
    required ApiClient api,
    VerificadorSms? sms,
    DateTime Function()? ahora,
  }) : _api = api,
       _sms = sms,
       _ahora = ahora ?? DateTime.now;

  final ApiClient _api;
  final VerificadorSms? _sms;
  final DateTime Function() _ahora;

  /// Envíos de Firebase en curso: id de Firebase → app que lo pidió. Solo en
  /// memoria; el id lleva [_prefijoFirebase] para distinguirlo del servidor.
  final _firebase = <String, AppCuenta>{};
  static const _prefijoFirebase = 'firebase:';

  /// Espera de la app antes de ofrecer otro SMS de Firebase, que no la informa.
  static const esperaReenvioSms = Duration(seconds: 30);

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
    // `modo: firebase` (SMS): el código lo envía Firebase desde la app.
    if (c['modo'] == 'firebase') return _enviarSms(telefono.trim(), app);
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

  Future<VerificacionIniciada> _enviarSms(
    String telefono,
    AppCuenta app,
  ) async {
    final sms = _sms;
    if (sms == null) throw const VerificacionCanalNoDisponible();
    final envio = await sms.enviar(telefono);
    final id = '$_prefijoFirebase${envio.id}';
    _firebase[id] = app;
    return VerificacionIniciada(
      verificacionId: id,
      expiraEn: null,
      reenviarEn: _ahora().add(esperaReenvioSms),
      codigoAutomatico: envio.codigoAutomatico,
      verificadoAutomatico: envio.idTokenAutomatico?.asyncMap((idToken) async {
        final token = await _canjear(idToken, app);
        _firebase.remove(id);
        return token;
      }),
    );
  }

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) async {
    final app = _firebase[verificacionId];
    final sms = _sms;
    if (app != null && sms != null) {
      final idToken = await sms.idToken(
        id: verificacionId.substring(_prefijoFirebase.length),
        codigo: codigo.trim(),
      );
      final token = await _canjear(idToken, app);
      _firebase.remove(verificacionId);
      return token;
    }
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

  /// Canjea el ID token de Firebase por el token de verificación de la API.
  Future<TokenDeVerificacion> _canjear(String idToken, AppCuenta app) async {
    final c = await _llamar(
      () => _api.post(
        '/api/verificacion-celular/firebase',
        data: {'firebase_id_token': idToken, 'app': app.codigo},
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
      // El ID token de Firebase no sirvió (vencido o de otro proyecto): se
      // reintenta, no es culpa del código que escribió la persona.
      case 422 when codigo == 'firebase_token_invalido':
        return const VerificacionErrorDesconocido();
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
