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
/// Maps (ADR 0032); cuando no puede montarse (sin clave en el build, fuera de
/// Android e iOS y bajo `flutter test`) se muestra una tarjeta «Mapa no
/// disponible» (`MapaNoDisponibleCampo`), sin mapa de respaldo.
abstract final class ConfiguracionMapa {
  /// ¿Google Maps está disponible? Falso fuera de Android e iOS, bajo
  /// `flutter test` y, tras [detectarClaveGoogle], si el build no trae clave.
  /// Una prueba puede cambiarlo.
  static bool conGoogle = googleMapsDisponible();

  /// ¿Los mapas se dibujan con Google Maps? Si no, muestran la tarjeta
  /// «Mapa no disponible».
  static bool usaGoogle() => conGoogle;

  /// Canal con el lado nativo, que dice si el build trae clave de Google
  /// Maps (`android/local.properties` o `ios/Flutter/Secretos.xcconfig`).
  static const canalNativo = MethodChannel('com.agrocom.agroya/mapas');

  /// Pregunta al lado nativo si hay clave de Google Maps; sin clave, los
  /// mapas muestran «Mapa no disponible». Se llama una vez al arrancar. Si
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

  /// Color del mapa mientras Google Maps carga.
  static Color fondo(PaletaCampo paleta) => paleta.brillo == Brightness.dark
      ? ColoresCampo.mapaVacioOscuro
      : ColoresCampo.mapaVacioClaro;
}
