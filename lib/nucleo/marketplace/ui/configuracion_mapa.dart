import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../ui/colores_campo.dart';
import '../../ui/paleta_campo.dart';

/// ¿Se puede montar Google Maps en esta plataforma? Solo en Android e iOS y
/// fuera de `flutter test`, donde una vista de plataforma no se dibuja.
bool googleMapsDisponible() {
  if (kIsWeb) return false;
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    return false;
  }
  return !Platform.environment.containsKey('FLUTTER_TEST');
}

/// Proveedor de mapa de toda la app. Todos los mapas se dibujan sobre Google
/// Maps; `flutter_map` es el respaldo cuando Google Maps no puede montarse
/// (sin clave en el build, fuera de Android e iOS y bajo `flutter test`).
abstract final class ConfiguracionMapa {
  /// Interruptor global de las teselas de red. Los tests y las capturas lo
  /// apagan para no depender de la red: el mapa queda con el fondo y lo que
  /// lleva encima, dibujado con `flutter_map`.
  static bool teselas = true;

  /// ¿Google Maps está disponible? Falso fuera de Android e iOS, bajo
  /// `flutter test` y, tras [detectarClaveGoogle], si el build no trae clave.
  /// Una prueba puede cambiarlo.
  static bool conGoogle = googleMapsDisponible();

  /// ¿Este mapa se dibuja con Google Maps? Con teselas (o [conTeselas] si el
  /// mapa lo fija) y con Google Maps disponible.
  static bool usaGoogle([bool? conTeselas]) =>
      (conTeselas ?? teselas) && conGoogle;

  /// Canal con el lado nativo, que dice si el build trae clave de Google
  /// Maps (`android/local.properties` o `ios/Flutter/Secretos.xcconfig`).
  static const canalNativo = MethodChannel('com.agrocom.agroya/mapas');

  /// Pregunta al lado nativo si hay clave de Google Maps; sin clave, los
  /// mapas usan el respaldo `flutter_map`. Se llama una vez al arrancar. Si
  /// el lado nativo no responde, no cambia nada. La clave nunca llega a Dart:
  /// solo si existe.
  static Future<void> detectarClaveGoogle({
    MethodChannel canal = canalNativo,
  }) async {
    if (!conGoogle) return;
    try {
      final tiene = await canal.invokeMethod<bool>('tieneClaveGoogle');
      if (tiene == false) conGoogle = false;
    } on MissingPluginException {
      // Sin el canal nativo: se queda como estaba.
    } on PlatformException {
      // Ídem.
    }
  }

  /// Teselas del respaldo `flutter_map` (OpenStreetMap, sin clave).
  static const urlTeselas = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const agenteUsuario = 'com.agrocom.agroya';

  /// Velo `map-dim` que va sobre las teselas, según el modo de la paleta.
  static Color velo(PaletaCampo paleta) => paleta.esCampo
      ? ColoresCampo.veloMapaCampo
      : paleta.brillo == Brightness.dark
      ? ColoresCampo.veloMapaOscuro
      : ColoresCampo.veloMapaClaro;

  /// Color del mapa sin teselas (sin red o mientras cargan).
  static Color fondo(PaletaCampo paleta) => paleta.brillo == Brightness.dark
      ? ColoresCampo.mapaVacioOscuro
      : ColoresCampo.mapaVacioClaro;
}
