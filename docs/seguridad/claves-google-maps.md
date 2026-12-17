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

### Huellas de Android

Huellas públicas para la **clave de Maps Android de producción** (las cuatro entradas: cada paquete con la huella de la clave de subida y con la de la clave de firma de Play, que es la que firma lo que instalan los usuarios):

| Paquete | Certificado | SHA-1 |
|---|---|---|
| `com.agrocom.agroya.cliente` | Clave de subida (`upload`) | `42:DF:1A:1D:D7:6A:F7:C2:3F:39:B1:CE:0D:40:66:E7:79:A1:08:94` |
| `com.agrocom.agroya.cliente` | Clave de firma de Play | Pendiente: se obtiene en Play Console › Integridad de la app › Firma de apps después del primer AAB |
| `com.agrocom.agroya.operador` | Clave de subida (`upload`) | `42:DF:1A:1D:D7:6A:F7:C2:3F:39:B1:CE:0D:40:66:E7:79:A1:08:94` |
| `com.agrocom.agroya.operador` | Clave de firma de Play | Pendiente: se obtiene en Play Console › Integridad de la app › Firma de apps después del primer AAB |

La clave de subida es `agrocom-upload.jks`, alias `upload`, compartida por `cliente`, `operador` y Qr-access. Su SHA-256 es `56:19:50:3E:7E:21:6F:FF:B4:C1:2F:50:06:B1:43:CF:2B:CD:49:4A:89:6C:2F:4C:76:3F:AD:5E:E3:C3:D5:C6`.

La clave de **desarrollo** (otra clave de Maps, nunca la de producción) admite la huella del keystore de debug (`~/.android/debug.keystore`): SHA-1 `5D:36:78:75:82:5C:2D:F9:DA:04:2A:B4:0D:62:8A:81:3F:01:8C:CE`. Esa huella nunca va en la clave de producción.

Para comprobar las huellas de un keystore (pide la contraseña por la terminal; nunca la pongas en la línea de comandos):

```bash
keytool -list -v -keystore "/Users/miguel/Documents/Play Store/agrocom-upload.jks" -alias upload
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey
```

Las huellas son públicas; las contraseñas no se documentan en ningún lado.

## En pruebas

`flutter test` no puede mostrar una vista de plataforma: con `ConfiguracionMapa.conGoogle` en falso (lo es por defecto bajo `flutter test`) todos los mapas muestran la tarjeta «Mapa no disponible». Las pruebas de pantalla que tocan un pin o marcan un punto llaman al `alSeleccionar`, `alTocar` o `alMarcar` del mapa, el mismo camino que toma el toque sobre Google Maps.
