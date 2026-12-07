# Permisos por flavor

Google Play y la App Store penalizan los permisos declarados y no usados y exigen un texto de propósito claro por cada permiso sensible. Cada flavor declara solo lo que ejecuta. La fuente de verdad de lo que exigen las tiendas es `docs/politicas/tiendas-y-privacidad.md` de `agrocom-api` (sección 1.7).

## Android

Los permisos propios de cada flavor viven en su source set; el manifest común (`android/app/src/main/AndroidManifest.xml`) solo declara lo compartido. Gradle fusiona el manifest del flavor sobre el común, y los plugins aportan los suyos al fusionado.

| Permiso o característica | `cliente` | `operador` | Por qué |
| --- | --- | --- | --- |
| `INTERNET` | sí | sí | Negociar, rescindir, calificar, chatear y subir fotos; el tráfico en claro está prohibido en release |
| `CAMERA` (+ `uses-feature camera` y `camera.autofocus` con `required=false`) | sí | sí | Fotos de perfil, terreno, documentos y chat. Permiso de ejecución: se pide con el motivo explicado justo antes de abrir la cámara (`lib/nucleo/permisos`). Declarado, el intent de captura exige que esté concedido; sin cámara el dispositivo sigue instalando y elige de galería |
| `ACCESS_FINE_LOCATION` y `ACCESS_COARSE_LOCATION` | sí | sí | «Usar mi ubicación» centra el mapa (operador: mapa de solicitudes; cliente: Propiedades, «¿Dónde fumigamos?» y agregar o editar propiedad); la posición se usa en el dispositivo y no se envía ni se guarda. Se declaran las dos para que en Android 12+ la persona elija precisa o aproximada. No hay ubicación en segundo plano ni servicio en primer plano |
| `POST_NOTIFICATIONS` | no | sí | El operador recibe avisos locales de solicitudes nuevas. El cliente no tiene avisos hoy |
| `uses-feature camera.flash` (`required=false`) | no | sí | Linterna de emergencia del operador (`torch_light`); no excluye dispositivos sin flash |
| `USE_BIOMETRIC` | sí | sí | Desbloquear con huella o rostro el token ya guardado (opcional, ADR 0026); lo aporta `local_auth` |
| `ACCESS_NETWORK_STATE`, `VIBRATE` | `ACCESS_NETWORK_STATE` | ambos | Los aportan `connectivity_plus` y `flutter_local_notifications`; son permisos normales, sin aviso al usuario. El cliente quita `VIBRATE` |

Los dos flavors declaran `CAMERA` en el manifest común y la piden en ejecución antes de abrir la cámara; la linterna usa `CameraManager.setTorchMode`, que no la exige. Ninguno declara almacenamiento amplio ni `READ_MEDIA_*` ni `READ_EXTERNAL_STORAGE`: la galería usa el selector de fotos del sistema (Photo Picker en Android 13+ y `ACTION_GET_CONTENT` en versiones anteriores, PHPicker en iOS), que solo entrega lo que la persona elige y no pide permiso en ninguna versión.

### Cuándo se pide cada permiso (`lib/nucleo/permisos`)

Nunca al arrancar. `asegurarPermiso` explica el motivo, luego muestra el aviso del sistema; si se niega explica qué se pierde, y si el sistema ya no deja preguntar ofrece «Abrir ajustes».

«Usar mi ubicación» (`lib/nucleo/marketplace/ui/boton_mi_ubicacion_campo.dart`) recorre ese flujo y después lee la posición una vez (`UbicacionPuntual`, precisión media, 15 s y, si no llega, la última conocida). Concedido: centra el mapa y dibuja el punto «estás aquí». «Ahora no»: no pregunta al sistema. Denegado: explica que el mapa sigue funcionando. Denegado para siempre o restringido: ofrece «Abrir ajustes» y tacha la mira. Ubicación del teléfono apagada: hoja «La ubicación del teléfono está apagada» con «Activar ubicación» (ajustes de ubicación). Sin lectura: un aviso y el mapa queda donde estaba. Solo la aproximada concedida (Android 12+): `permission_handler` la informa como denegada porque mira la precisa, así que `PermisosServicioReal` consulta también `geolocator` y la cuenta como concedida, sin volver a preguntar en cada toque.

| Permiso | Android | iOS | Dónde se pide |
| --- | --- | --- | --- |
| Cámara | todas las versiones (`CAMERA`) | `NSCameraUsageDescription` | Al tomar foto: perfil, terreno, registro del proveedor, chat |
| Galería | no requerido (selector del sistema) | no requerido (PHPicker) | — |
| Ubicación | `ACCESS_COARSE/FINE_LOCATION` en los dos flavors, desde Android 10 (minSdk 29) en adelante; en Android 12+ la persona elige aproximada o precisa y con la aproximada el mapa se centra igual | `NSLocationWhenInUseUsageDescription` (también la precisión reducida de iOS 14+) | Al tocar el botón flotante «Usar mi ubicación» (`BotonMiUbicacionCampo`) en los mapas de las dos apps. El mapa funciona sin ella |
| Notificaciones | `POST_NOTIFICATIONS` (Android 13+, solo `operador`) | aviso del sistema | Al activar «Nuevas solicitudes» en avisos |

En el simulador de iOS no hay cámara, así que el aviso de cámara no aparece; en el emulador de Android aparece con el emulador de cámara activo.

Los plugins `flutter_local_notifications` y `geolocator` están en el `pubspec.yaml` compartido, y sus manifests agregan `POST_NOTIFICATIONS`, `VIBRATE` y el servicio de ubicación en primer plano a los dos flavors. `android/app/src/cliente/AndroidManifest.xml` los quita con `tools:node="remove"` (la ubicación mientras se usa sí la declara). Cuando el cliente reciba avisos, se retira la línea de `POST_NOTIFICATIONS` y se agrega su explicación previa.

Para ver el manifest fusionado de un flavor: `bin/probar flutter build apk --debug --flavor <flavor> -t lib/main_<flavor>.dart` y leer `build/app/intermediates/merged_manifests/<flavor>Debug/`.

`test/android/permisos_por_flavor_test.dart` falla si el cliente declara algo más que la ubicación mientras se usa (o si reaparecen `POST_NOTIFICATIONS`, la linterna o el servicio de ubicación), si alguien declara ubicación en segundo plano, o si el operador pierde los suyos.

## iOS

`ios/Runner/Info.plist` es uno solo para los dos flavors: separar un plist por flavor exige duplicar el archivo en cada configuración de build, y no se justifica mientras los textos sirvan a ambos. El texto de ubicación sirve a las dos apps: las dos la piden con «Usar mi ubicación».

| Clave | Quién la usa | Texto |
| --- | --- | --- |
| `NSCameraUsageDescription` | ambos | Selfie de verificación, documento y fotos del terreno, y quién las ve |
| `NSPhotoLibraryUsageDescription` | ambos | Fotos que la persona elige (perfil, logo, documentos, terreno); no se lee el resto de la galería |
| `NSLocationWhenInUseUsageDescription` | ambos | La ubicación se usa solo mientras la app está abierta y solo si toca «Usar mi ubicación», para centrar el mapa (y, en el operador, la distancia al lote); se usa solo en el teléfono, no se envía ni se guarda (ADR 0025, punto 13) |
| `NSFaceIDUsageDescription` | ambos | Desbloquear la sesión en este teléfono si la persona lo activa; la biometría no sale del teléfono (ADR 0026) |
| `UIBackgroundModes` = `remote-notification` | ambos | Reservado para el push remoto; no hace nada hasta que exista el entitlement `aps-environment` (ADR 0026, punto 5) |

`ios/Runner/PrivacyInfo.xcprivacy` es el manifiesto de privacidad de la app: sin rastreo, datos recogidos y APIs de motivo requerido. Está incluido en la fase de recursos del target `Runner`.

No hay ubicación permanente ni micrófono. El permiso de notificaciones de iOS no lleva clave en el plist: lo pide el plugin en ejecución. Cada permiso se pide en contexto, con el motivo explicado antes del aviso del sistema (`nucleo/permisos`, ADR 0024 y 0026).

## Lo que no se declara, y por qué

`SYSTEM_ALERT_WINDOW`, `RECEIVE_BOOT_COMPLETED`, `FOREGROUND_SERVICE`, `ACCESS_BACKGROUND_LOCATION`, `READ_MEDIA_*` y `READ_EXTERNAL_STORAGE` quedan fuera: ningún flujo los usa y Google Play los revisa a mano. `CAMERA` sí se declara (tabla de arriba). Detalle y condiciones para reabrirlos en el ADR 0026.
