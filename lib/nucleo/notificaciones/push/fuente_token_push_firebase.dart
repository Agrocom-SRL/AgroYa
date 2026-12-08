import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../entorno/config_firebase.dart';
import '../domain/fuente_token_push.dart';

/// Token de push desde Firebase Messaging. Firebase se inicia al primer uso
/// con las opciones de [ConfigFirebase], sin archivo nativo.
class FuenteTokenPushFirebase implements FuenteTokenPush {
  FuenteTokenPushFirebase(this._config);

  /// La fuente que corresponde a [config]: Firebase si está completa, nula
  /// si falta algún valor.
  static FuenteTokenPush segun(ConfigFirebase config) => config.configurado
      ? FuenteTokenPushFirebase(config)
      : const FuenteTokenPushNula();

  final ConfigFirebase _config;
  Future<FirebaseApp>? _inicio;

  Future<FirebaseMessaging> _mensajeria() async {
    final inicio = _inicio ??= Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: _config.apiKey,
        appId: _config.appId,
        messagingSenderId: _config.messagingSenderId,
        projectId: _config.projectId,
      ),
    );
    try {
      await inicio;
    } on Object {
      // Un inicio fallido no queda guardado: el próximo uso reintenta.
      _inicio = null;
      rethrow;
    }
    return FirebaseMessaging.instance;
  }

  @override
  bool get configurada => _config.configurado;

  // `getToken` y `onTokenRefresh` están marcados como obsoletos a favor de
  // `register()` y `onRegistered`, pero esos entregan el identificador de
  // instalación (FID), no el token de registro de FCM que hoy espera
  // `POST /api/dispositivos`. Cambiar de uno a otro es un cambio de contrato
  // con el servidor, no de esta clase.

  @override
  Future<String?> obtenerToken() async =>
      // ignore: deprecated_member_use
      (await _mensajeria()).getToken();

  @override
  Stream<String> get renovaciones async* {
    // ignore: deprecated_member_use
    yield* (await _mensajeria()).onTokenRefresh;
  }

  @override
  Future<bool> pedirPermiso() async {
    final ajustes = await (await _mensajeria()).requestPermission();
    return ajustes.authorizationStatus == AuthorizationStatus.authorized ||
        ajustes.authorizationStatus == AuthorizationStatus.provisional;
  }
}
