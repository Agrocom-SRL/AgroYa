/// Configuración de Firebase (solo mensajería push) que recibió este build
/// por `--dart-define-from-file` (ADR 0004). No hay `google-services.json` ni
/// plugin nativo: las opciones se pasan a `Firebase.initializeApp`.
///
/// `FIREBASE_APP_ID` es distinto por flavor: cada archivo de entorno define el
/// de su app. Si falta cualquier valor no hay push y la app sigue con los
/// avisos dentro de la app (igual que «sin clave no hay mapa»).
class ConfigFirebase {
  const ConfigFirebase({
    required this.apiKey,
    required this.appId,
    required this.messagingSenderId,
    required this.projectId,
  });

  /// La configuración de este build.
  static const entorno = ConfigFirebase(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_APP_ID'),
    messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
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
