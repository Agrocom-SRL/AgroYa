# Permisos por flavor

Google Play y la App Store penalizan los permisos declarados y no usados y exigen un texto de propósito claro por cada permiso sensible. Cada flavor declara solo lo que ejecuta. La fuente de verdad de lo que exigen las tiendas es `docs/politicas/tiendas-y-privacidad.md` de `agroya-web` (sección 1.7).

## Android

Los permisos propios de cada flavor viven en su source set; el manifest común (`android/app/src/main/AndroidManifest.xml`) solo declara lo compartido. Gradle fusiona el manifest del flavor sobre el común, y los plugins aportan los suyos al fusionado.

| Permiso o característica | `cliente` | `operador` | Por qué |
| --- | --- | --- | --- |
| `INTERNET` | sí | sí | Negociar, rescindir, calificar, chatear y subir fotos; el tráfico en claro está prohibido en release |
| `CAMERA` (+ `uses-feature camera` y `camera.autofocus` con `required=false`) | sí | sí | Fotos de perfil, terreno, documentos y chat. Permiso de ejecución: se pide con el motivo explicado justo antes de abrir la cámara (`lib/nucleo/permisos`). Declarado, el intent de captura exige que esté concedido; sin cámara el dispositivo sigue instalando y elige de galería |
| `ACCESS_FINE_LOCATION` y `ACCESS_COARSE_LOCATION` | sí | sí | «Usar mi ubicación» centra el mapa (operador: mapa de solicitudes; cliente: Propiedades, «¿Dónde fumigamos?» y agregar o editar propiedad); la posición se usa en el dispositivo y no se envía ni se guarda. Se declaran las dos para que en Android 12+ la persona elija precisa o aproximada. No hay ubicación en segundo plano ni servicio en primer plano |
| `POST_NOTIFICATIONS` | sí | sí | Notificaciones del sistema: los push del servidor (Firebase Messaging) y los avisos de la bandeja que la app presenta en sus canales. El operador recibe solicitudes nuevas, ofertas, el trabajo y mensajes; el cliente, ofertas y contraofertas, el trabajo y mensajes. Qué se notifica lo decide el servidor |
| `USE_FULL_SCREEN_INTENT` | no | sí | La alarma de nueva solicitud abre la solicitud sobre la pantalla bloqueada (notificación de pantalla completa, categoría alarma). Desde Android 14 el usuario puede retirarlo: el Inicio del operador lo avisa y lleva a su ajuste. **Play Console pide la declaración de uso de pantalla completa** (alarma de solicitud nueva) |
| `SYSTEM_ALERT_WINDOW` | no | sí | «Mostrar sobre otras apps», pedido por el dueño para que la alarma aparezca aunque el operador esté en otra app. Se pide desde el aviso del Inicio, con su motivo; es un permiso especial (se concede en una pantalla de ajustes). **Declaración y justificación en Play Console** |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | no | sí | Excluir la app de la optimización de batería para no perder solicitudes con la app cerrada o la pantalla apagada. Se pide desde el aviso del Inicio; Play restringe este permiso a apps cuyo caso lo justifica (alarmas y avisos críticos): **justificarlo en Play Console** |
| `USE_BIOMETRIC` | sí | sí | Desbloquear con huella o rostro el token ya guardado (opcional, ADR 0026); lo aporta `local_auth` |
| `ACCESS_NETWORK_STATE`, `VIBRATE` | sí | sí | Los aportan `connectivity_plus` y `flutter_local_notifications` (los canales de ofertas y mensajes vibran); son permisos normales, sin aviso al usuario |
| `WAKE_LOCK`, `com.google.android.c2dm.permission.RECEIVE` | sí | sí | Los aporta `firebase_messaging` para recibir el push; son permisos normales, sin aviso al usuario |

Los dos flavors declaran `CAMERA` en el manifest común y la piden en ejecución antes de abrir la cámara. Ninguno declara almacenamiento amplio ni `READ_MEDIA_*` ni `READ_EXTERNAL_STORAGE`: la galería usa el selector de fotos del sistema (Photo Picker en Android 13+ y `ACTION_GET_CONTENT` en versiones anteriores, PHPicker en iOS), que solo entrega lo que la persona elige y no pide permiso en ninguna versión.

### Cuándo se pide cada permiso (`lib/nucleo/permisos`)

Nunca al arrancar. `asegurarPermiso` explica el motivo, luego muestra el aviso del sistema; si se niega explica qué se pierde, y si el sistema ya no deja preguntar ofrece «Abrir ajustes».

«Usar mi ubicación» (`lib/nucleo/marketplace/ui/boton_mi_ubicacion_campo.dart`) recorre ese flujo y después lee la posición una vez (`UbicacionPuntual`, precisión media, 15 s y, si no llega, la última conocida). Concedido: centra el mapa y dibuja el punto «estás aquí». «Ahora no»: no pregunta al sistema. Denegado: explica que el mapa sigue funcionando. Denegado para siempre o restringido: ofrece «Abrir ajustes» y tacha la mira. Ubicación del teléfono apagada: hoja «La ubicación del teléfono está apagada» con «Activar ubicación» (ajustes de ubicación). Sin lectura: un aviso y el mapa queda donde estaba. Solo la aproximada concedida (Android 12+): `permission_handler` la informa como denegada porque mira la precisa, así que `PermisosServicioReal` consulta también `geolocator` y la cuenta como concedida, sin volver a preguntar en cada toque.

| Permiso | Android | iOS | Dónde se pide |
| --- | --- | --- | --- |
| Cámara | todas las versiones (`CAMERA`) | `NSCameraUsageDescription` | Al tomar foto: perfil, terreno, registro del proveedor, chat |
| Galería | no requerido (selector del sistema) | no requerido (PHPicker) | — |
| Ubicación | `ACCESS_COARSE/FINE_LOCATION` en los dos flavors, desde Android 10 (minSdk 29) en adelante; en Android 12+ la persona elige aproximada o precisa y con la aproximada el mapa se centra igual | `NSLocationWhenInUseUsageDescription` (también la precisión reducida de iOS 14+) | Al tocar el botón flotante «Usar mi ubicación» (`BotonMiUbicacionCampo`) en los mapas de las dos apps. El mapa funciona sin ella |
| Notificaciones | `POST_NOTIFICATIONS` (Android 13+, los dos flavors) | aviso del sistema (lo pide `flutter_local_notifications`, que también autoriza el push) | Operador: al activar «Solicitudes nuevas» en Notificaciones. Cliente: después de publicar su primera solicitud, una sola vez por teléfono (`ofrecerNotificacionesTrasPublicar`), con su propio motivo; si dice «Ahora no» o lo niega no se insiste, y puede activarlas en los ajustes del teléfono |

En el simulador de iOS no hay cámara, así que el aviso de cámara no aparece; en el emulador de Android aparece con el emulador de cámara activo.

### Canales de notificación

Cada categoría de aviso del servidor (`CategoriaAviso`, ADR 0072 de `agroya-web`) es un canal de Android con su id versionado, su sonido y su importancia, y una categoría de iOS con el mismo id (ADR 0036 de esta app). `NotificadorLocalPlugin` los crea al iniciar la app con sesión, antes del primer push: el servidor manda el `channel_id` en el push y, con la app en segundo plano, Android lo muestra en ese canal solo si ya existe. Al iniciar borra los canales viejos sin versión (`nuevas_solicitudes`, `ofertas`, `mensajes`).

| Categoría | Canal de Android | Sonido | Apps |
| --- | --- | --- | --- |
| `nuevas_solicitudes` (alarma) | `nuevas_solicitudes_v2` | `agroya_nueva_solicitud` (29,5 s, uso alarma) | operador |
| `ofertas_recibidas` | `ofertas_v2` | `agroya_oferta` | las dos |
| `estado_de_mis_ofertas` | `estado_de_mis_ofertas_v1` | del sistema | las dos |
| `cambios_de_solicitud` | `cambios_de_solicitud_v1` | del sistema | operador |
| `adjudicacion` | `adjudicacion_v1` | `agroya_oferta` | las dos |
| `cancelaciones` | `cancelaciones_v1` | `agroya_rescision` | las dos |
| `rescisiones` | `rescisiones_v1` | `agroya_rescision` | las dos |
| `mensajes` | `mensajes_v2` | `agroya_mensaje` | las dos |
| `trabajo` | `trabajo_v1` | del sistema | las dos |
| `cuenta` (crítica) | `cuenta` | del sistema | las dos |
| `soporte` | `soporte_v1` | del sistema | las dos |

Además existe `nuevas_solicitudes_omitida_v1` (solo operador, sin sonido): ahí queda la alarma tras «Omitir». Los sonidos están en `android/app/src/main/res/raw/` (mensaje, oferta, rescisión), `android/app/src/operador/res/raw/` (la alarma, solo operador) e `ios/Runner/Sonidos/` (los `.caf`, en el target Runner de los dos flavors). **La alarma es provisional y sin licencia verificada: reemplazarla antes de publicar** (`assets/sonidos/LICENCIAS.md`).

iOS: la alarma usa `interruptionLevel: timeSensitive`, con la capacidad *Time Sensitive Notifications* (`com.apple.developer.usernotifications.time-sensitive` en `Runner.entitlements`, compartido por los dos flavors; el App ID de cada app debe tenerla habilitada en el portal de Apple). No se usan alertas críticas.

### Aviso de permisos de la alarma (operador)

El Inicio del operador (con la cuenta aprobada) muestra una tarjeta mientras falte alguno de: notificaciones, pantalla completa, mostrar sobre otras apps, batería sin optimizar o el canal de solicitudes nuevas silenciado en los ajustes del teléfono. Explica por qué es crucial y lleva a activar el siguiente paso; desaparece cuando todo está bien y se vuelve a evaluar al volver a primer plano (`lib/operador/alarma`). En iOS solo cuentan las notificaciones. El canal de plataforma `com.agrocom.agroya/avisos` (`MainActivity`) abre los ajustes de un canal, dice si está silenciado y consulta y abre el permiso de pantalla completa.

### Lo que aportan los plugins y se quita

`geolocator` declara un servicio de ubicación en primer plano (`GeolocatorLocationService`, `foregroundServiceType="location"`) para seguir la posición con la app cerrada. Ninguna app lo usa: las dos leen una posición puntual (`getCurrentPosition`) al tocar «Usar mi ubicación», sin stream ni `foregroundNotificationConfig`. Por eso los manifests de `cliente` y `operador` lo quitan con `tools:node="remove"`, y el fusionado no declara `FOREGROUND_SERVICE` ni `FOREGROUND_SERVICE_LOCATION`. Tampoco hay `SCHEDULE_EXACT_ALARM` ni `USE_EXACT_ALARM`: la alarma de la oferta del cliente (`alarma_oferta_pantalla.dart`) es una pantalla dentro de la app abierta, no una notificación programada ni de pantalla completa. La alarma de nueva solicitud del operador sí usa una notificación de pantalla completa (`USE_FULL_SCREEN_INTENT`, ADR 0036); el cliente no declara ninguno de estos permisos.

### Permisos fusionados (release)

| Flavor | Permisos |
| --- | --- |
| `cliente` | `INTERNET`, `CAMERA`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `POST_NOTIFICATIONS`, `USE_BIOMETRIC`, `USE_FINGERPRINT`, `ACCESS_NETWORK_STATE`, `WAKE_LOCK`, `VIBRATE`, `com.google.android.c2dm.permission.RECEIVE` y el `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` propio de AndroidX |
| `operador` | Los mismos, más `USE_FULL_SCREEN_INTENT`, `SYSTEM_ALERT_WINDOW` y `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` |

`USE_FINGERPRINT` lo aporta `local_auth` junto con `USE_BIOMETRIC`.

Para ver el manifest fusionado de un flavor sin compilar la app: generar el wrapper de Gradle una vez (`bin/probar flutter build apk --config-only --flavor cliente -t lib/main_cliente.dart`), correr `cd android && ../bin/probar ./gradlew :app:process<Flavor>ReleaseMainManifest` y leer `build/app/intermediates/merged_manifest/<flavor>Release/process<Flavor>ReleaseMainManifest/AndroidManifest.xml`.

`test/android/permisos_por_flavor_test.dart` falla si el cliente declara algo más que la ubicación mientras se usa y `POST_NOTIFICATIONS`, si vuelve a quitar las notificaciones, si alguna app deja de quitar el servicio de ubicación en primer plano o declara `FOREGROUND_SERVICE*`, si alguien declara ubicación en segundo plano, o si el operador pierde los suyos.

## iOS

`ios/Runner/Info.plist` es uno solo para los dos flavors: separar un plist por flavor exige duplicar el archivo en cada configuración de build, y no se justifica mientras los textos sirvan a ambos. El texto de ubicación sirve a las dos apps: las dos la piden con «Usar mi ubicación».

| Clave | Quién la usa | Texto |
| --- | --- | --- |
| `NSCameraUsageDescription` | ambos | Selfie de verificación, documento y fotos del terreno, y quién las ve |
| `NSPhotoLibraryUsageDescription` | ambos | Fotos que la persona elige (perfil, logo, documentos, terreno); no se lee el resto de la galería |
| `NSLocationWhenInUseUsageDescription` | ambos | La ubicación se usa solo mientras la app está abierta y solo si toca «Usar mi ubicación», para centrar el mapa; se usa solo en el teléfono, no se envía ni se guarda (ADR 0025, punto 13) |
| `NSFaceIDUsageDescription` | ambos | Desbloquear la sesión en este teléfono si la persona lo activa; la biometría no sale del teléfono (ADR 0026) |
| `UIBackgroundModes` = `remote-notification` | ambos | Push remoto de Firebase Messaging en las dos apps; el entitlement `aps-environment=production` (`ios/Runner/Runner.entitlements`) se enlaza en `Release-cliente` y `Release-operador` (ADR 0026, enmienda, y ADR 0034) |

`ios/Runner/PrivacyInfo.xcprivacy` es el manifiesto de privacidad de la app: sin rastreo, datos recogidos y APIs de motivo requerido. Está incluido en la fase de recursos del target `Runner`.

No hay ubicación permanente ni micrófono. El permiso de notificaciones de iOS no lleva clave en el plist: lo pide `flutter_local_notifications` en ejecución, en el mismo momento que en Android (operador al activar «Solicitudes nuevas»; cliente tras publicar su primera solicitud), y esa autorización sirve también para el push. Cada permiso se pide en contexto, con el motivo explicado antes del aviso del sistema (`nucleo/permisos`, ADR 0024 y 0026).

## Lo que no se declara, y por qué

`RECEIVE_BOOT_COMPLETED`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`, `ACCESS_BACKGROUND_LOCATION`, `READ_MEDIA_*` y `READ_EXTERNAL_STORAGE` quedan fuera: ningún flujo los usa y Google Play los revisa a mano. `CAMERA` sí se declara (tabla de arriba), y en el operador `USE_FULL_SCREEN_INTENT`, `SYSTEM_ALERT_WINDOW` y `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` para la alarma de nueva solicitud (ADR 0036). Detalle y condiciones para reabrirlos en el ADR 0026.
