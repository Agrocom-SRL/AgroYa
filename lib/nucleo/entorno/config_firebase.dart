/// Configuración de Firebase (solo mensajería push) que recibió este build
/// por `--dart-define-from-file` (ADR 0004). No hay `google-services.json` ni
/// plugin nativo: las opciones se pasan a `Firebase.initializeApp`.
///
/// Las dos apps se lanzan con el mismo archivo de entorno, y el appId de
/// Firebase es distinto por app: el archivo trae `FIREBASE_APP_ID_CLIENTE` y
/// `FIREBASE_APP_ID_OPERADOR`, y la raíz de composición de cada app elige la
/// suya ([cliente] u [operador]). La clave de API, el remitente y el proyecto
/// son comunes.
///
/// Si a una app le falta cualquiera de sus valores no hay push y sigue con
/// los avisos dentro de la app (igual que «sin clave no hay mapa»).
class ConfigFirebase {
  const ConfigFirebase({
    required this.apiKey,
    required this.appId,
    required this.messagingSenderId,
    required this.projectId,
  });

  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  /// La configuración de este build para la app `cliente`.
  static const cliente = ConfigFirebase(
    apiKey: _apiKey,
    appId: String.fromEnvironment('FIREBASE_APP_ID_CLIENTE'),
    messagingSenderId: _messagingSenderId,
    projectId: _projectId,
  );

  /// La configuración de este build para la app `operador`.
  static const operador = ConfigFirebase(
    apiKey: _apiKey,
    appId: String.fromEnvironment('FIREBASE_APP_ID_OPERADOR'),
    messagingSenderId: _messagingSenderId,
    projectId: _projectId,
  );

  final String apiKey;
  final String appId;
  final String messagingSenderId;
  final String projectId;

  /// Hay push solo si están los cuatro valores.
  bool get configurado =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      projectId.isNotEmpty;
}
