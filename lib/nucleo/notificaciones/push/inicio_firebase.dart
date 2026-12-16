import 'package:firebase_core/firebase_core.dart';

import '../../entorno/config_firebase.dart';

/// Inicia Firebase una sola vez con las opciones de [ConfigFirebase] (sin
/// archivo nativo) y comparte el inicio entre el token y los push. Un inicio
/// fallido no queda guardado: el próximo uso reintenta.
class InicioFirebase {
  InicioFirebase._(this._config);

  static final _porApp = <String, InicioFirebase>{};

  /// El inicio compartido de [config]: el token y los push de una misma app
  /// usan el mismo, así Firebase no se inicia dos veces.
  factory InicioFirebase.de(ConfigFirebase config) =>
      _porApp.putIfAbsent(config.appId, () => InicioFirebase._(config));

  final ConfigFirebase _config;
  Future<FirebaseApp>? _inicio;

  Future<FirebaseApp> asegurar() async {
    final inicio = _inicio ??= Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: _config.apiKey,
        appId: _config.appId,
        messagingSenderId: _config.messagingSenderId,
        projectId: _config.projectId,
      ),
    );
    try {
      return await inicio;
    } on Object {
      _inicio = null;
      rethrow;
    }
  }
}
