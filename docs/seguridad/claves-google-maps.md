# Claves de Google Maps

El mapa de solicitudes del operador usa Google Maps (`google_maps_flutter`). Los demás mapas siguen con `flutter_map` y teselas de OpenStreetMap, que no piden clave. Las claves de Google Maps son secretos: no entran al repo, a un prompt, a logs ni a capturas.

## iOS

1. Copia `ios/Flutter/Secretos.xcconfig.example` como `ios/Flutter/Secretos.xcconfig` (está en `.gitignore`).
2. Pon la clave en `MAPS_API_KEY_IOS=`.

Los `.xcconfig` de cada flavor y modo (`Debug-*`, `Profile-*`, `Release-*`, `Debug`, `Release`) incluyen ese archivo con `#include?`: si falta, el build sigue. `Info.plist` expone la clave como `GMSApiKey` y `AppDelegate.swift` la entrega a `GMSServices.provideAPIKey` solo si no está vacía. Sin clave la app no se cae; el mapa queda sin teselas.

## Android

1. En `android/local.properties` (fuera de git) agrega la línea `MAPS_API_KEY=` con la clave. También se acepta la variable de entorno `MAPS_API_KEY` (CI).
2. `android/app/build.gradle.kts` la pasa al manifiesto como `manifestPlaceholders["mapsApiKey"]`, y `AndroidManifest.xml` la declara en `com.google.android.geo.API_KEY`.

Si falta, el placeholder queda vacío: el build no falla y el mapa sale gris.

## Restricciones de la clave

En la consola de Google Cloud, cada clave se restringe a su plataforma y a los identificadores de la app: `com.agrocom.agroya.operador` y `com.agrocom.agroya.cliente` (bundle IDs en iOS; paquete y huella SHA-1 del certificado en Android), y solo a «Maps SDK for iOS» o «Maps SDK for Android».

## En pruebas

`flutter test` no puede mostrar una vista de plataforma: con `ConfiguracionMapa.google` en falso (lo es por defecto bajo `flutter test`) el mapa de solicitudes se dibuja con `flutter_map` sin teselas, con los mismos lotes y pines.
