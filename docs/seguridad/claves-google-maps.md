# Claves de Google Maps

Todos los mapas de las dos apps usan Google Maps (`google_maps_flutter`): el mapa de solicitudes del operador, los lotes (`MapaLote`), las propiedades (`MapaPuntosCampo`), ubicar un campo (`MapaPuntoCentralCampo`) y el mapa de «Publicar solicitud» (`MapaSolicitud`). Sin clave en el build no hay mapa: se muestra la tarjeta «Mapa no disponible» (`MapaNoDisponibleCampo`), sin mapa de respaldo. Los mapas llevan solo el marcador de la propiedad, sin lotes ni polígonos. Las claves de Google Maps son secretos: no entran al repo, a un prompt, a logs ni a capturas.

## Sin clave

Al arrancar, `ConfiguracionMapa.detectarClaveGoogle()` pregunta al lado nativo por el canal `com.agrocom.agroya/mapas` (método `tieneClaveGoogle`) si el build trae clave: `MainActivity.kt` mira el metadato `com.google.android.geo.API_KEY` y `AppDelegate.swift` si entregó `GMSApiKey` a `GMSServices`. Solo responde sí o no; la clave no llega a Dart. Sin clave, todos los mapas se dibujan con el respaldo `flutter_map`.

## iOS

1. Copia `ios/Flutter/Secretos.xcconfig.example` como `ios/Flutter/Secretos.xcconfig` (está en `.gitignore`).
2. Pon la clave en `MAPS_API_KEY_IOS=`.

Los `.xcconfig` de cada flavor y modo (`Debug-*`, `Profile-*`, `Release-*`, `Debug`, `Release`) incluyen ese archivo con `#include?`: si falta, el build sigue. `Info.plist` expone la clave como `GMSApiKey` y `AppDelegate.swift` la entrega a `GMSServices.provideAPIKey` solo si no está vacía. Sin clave la app no se cae y los mapas usan el respaldo.

## Android

1. En `android/local.properties` (fuera de git) agrega la línea `MAPS_API_KEY=` con la clave. También se acepta la variable de entorno `MAPS_API_KEY` (CI).
2. `android/app/build.gradle.kts` la pasa al manifiesto como `manifestPlaceholders["mapsApiKey"]`, y `AndroidManifest.xml` la declara en `com.google.android.geo.API_KEY`.

Si falta, el placeholder queda vacío: el build no falla y los mapas muestran «Mapa no disponible».

## Restricciones de la clave

En la consola de Google Cloud, cada clave se restringe a su plataforma y a los identificadores de la app: `com.agrocom.agroya.operador` y `com.agrocom.agroya.cliente` (bundle IDs en iOS; paquete y huella SHA-1 del certificado en Android), y solo a «Maps SDK for iOS» o «Maps SDK for Android».

## En pruebas

`flutter test` no puede mostrar una vista de plataforma: con `ConfiguracionMapa.conGoogle` en falso (lo es por defecto bajo `flutter test`) todos los mapas muestran la tarjeta «Mapa no disponible». Las pruebas de pantalla que tocan un pin o marcan un punto llaman al `alSeleccionar`, `alTocar` o `alMarcar` del mapa, el mismo camino que toma el toque sobre Google Maps.
