import '../data/ajustes_de_avisos_nativos.dart';

/// Lo que la app necesita del sistema Android para sus avisos y no tiene un
/// plugin: abrir los ajustes de un canal, saber si un canal está silenciado y
/// el permiso de pantalla completa (Android 14+). Abstracto para fakearlo en
/// las pruebas sin canal de plataforma; en iOS y bajo `flutter test` no hace
/// nada.
abstract interface class AjustesDeAvisos {
  /// El que usan las pantallas; las pruebas lo reemplazan.
  static AjustesDeAvisos instancia = const AjustesDeAvisosNativos();

  /// Solo Android tiene canales por categoría y estos permisos.
  bool get esAndroid;

  /// Abre los ajustes del sistema del canal [canalAndroid].
  Future<void> abrirCanal(String canalAndroid);

  /// ¿El usuario silenció ese canal en los ajustes del sistema? `false` si no
  /// se puede saber (el canal aún no existe, o no es Android).
  Future<bool> canalSilenciado(String canalAndroid);

  /// ¿Puede la app abrir notificaciones de pantalla completa? Siempre sí
  /// antes de Android 14 (el permiso se concede al instalar).
  Future<bool> pantallaCompletaPermitida();

  /// Abre la pantalla de ajustes de «pantalla completa» de esta app.
  Future<void> abrirPantallaCompleta();
}
