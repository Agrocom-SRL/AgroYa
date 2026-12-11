/// URL base de la API que recibió este build. Fallback solo para `flutter
/// run` sin flags — cualquier build real (operador en campo, staging,
/// producción) SIEMPRE pasa --dart-define-from-file. Ver
/// docs/decisiones/0004-configuracion-entorno-dart-define-from-file.md.
/// Pública para que los `main_*.dart` y la composición usen el mismo valor
/// que `ApiClient`, no una copia.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);
