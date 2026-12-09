# Publicar las dos apps en Google Play

Guía para dar de alta en Google Play Console las dos apps de AgroYa, en el orden en que se hace, con los textos ya
resueltos. Son **dos apps distintas en Play** (un formulario de cada cosa por paquete):

| App | Paquete | Nombre en Play | Metadatos para `supply` |
|---|---|---|---|
| Cliente | `com.agrocom.agroya.cliente` | AgroYa | `fastlane/metadata/android-cliente/es-419/` |
| Operador | `com.agrocom.agroya.operador` | AgroYa Operador | `fastlane/metadata/android-operador/es-419/` |

Fuentes del producto: `CLAUDE.md`, `lib/cliente/README.md`, `lib/operador/README.md`, `docs/seguridad/permisos.md` y,
en `agroya-web`, `docs/politicas/tiendas-y-privacidad.md` (mapa de datos y requisitos de las tiendas, consultado el
2026-11-26) y `docs/politicas/eliminacion_de_cuenta.md`. Los requisitos de Google se consultaron el **2026-12-09** en la
ayuda oficial de Play Console; lo que no se pudo confirmar dice **a confirmar**. Los nombres de los menús de Play Console
cambian seguido: si uno no coincide, búscalo por el nombre en inglés que va entre paréntesis.

Los nombres de los secrets de GitHub, el environment `tiendas` y los workflows están en
[`docs/seguridad/configurar-tiendas.md`](../seguridad/configurar-tiendas.md); esta guía no los repite.

## 0. Lo que ya se hizo con AccesoQR (y se reutiliza)

La vez anterior se publicó **AccesoQR** (repo `Agrocom-SRL/Qr-access`, guía `docs/gestion/publicar-android-ci.md`). Eso
dice cómo quedó la cuenta de Play de Agrocom:

- **Ya existe una cuenta de desarrollador de Play** con AccesoQR adentro. Las apps de AgroYa se crean en esa misma
  cuenta (mismo titular, misma ficha de desarrollador). Es una cuenta **personal** (paso 1).
- **Se creó un proyecto de Google Cloud** (el ejemplo de la guía era `agrocom-acceso-publicacion`) con la
  *Google Play Android Developer API* habilitada y una cuenta de servicio (`publicador-play`) invitada en Play Console
  con permisos **solo sobre AccesoQR**. Para AgroYa se recomienda **una cuenta de servicio nueva** en ese mismo proyecto
  (paso 9): así cada repo tiene su credencial y se puede revocar una sin tocar la otra.
- En AccesoQR la clave de la cuenta de servicio se cargó como JSON plano en un secret de **repositorio**. En AgroYa va en
  **base64** y solo en el environment `tiendas` (detalle en `configurar-tiendas.md`).
- La firma usó Play App Signing con una clave de subida propia de AccesoQR. AgroYa usa **su propia** clave de subida
  (`docs/seguridad/firma-release.md`), la misma para sus dos apps (paso 8).

## 1. Antes de empezar: la cuenta es personal

La cuenta de Play Console de Agrocom es **personal** (confirmado por el dueño). Las cuentas personales creadas después del
13 de noviembre de 2023 deben hacer una **prueba cerrada con al menos 12 testers inscritos durante 14 días seguidos**
antes de poder pedir acceso a producción
([Requisitos de prueba para cuentas personales nuevas](https://support.google.com/googleplay/android-developer/answer/14151465),
consultado el 2026-12-09). Para AgroYa se cumple **por cada app**: AgroYa y AgroYa Operador hacen su propia prueba
cerrada y piden su propio acceso a producción. El plan con calendario está en el paso 6.

Consecuencia práctica: entre la primera prueba interna y producción pasan **al menos 14 días más la revisión de Google, por app**, y las dos pruebas
cerradas pueden correr a la vez.

## 2. Crear cada app

Play Console → **Todas las apps** → **Crear app**. Se hace dos veces, con estos valores:

| Campo | Cliente | Operador |
|---|---|---|
| Nombre de la app | `AgroYa` | `AgroYa Operador` |
| Idioma predeterminado | **Español (Latinoamérica) – es-419** | igual |
| App o juego | App | App |
| Gratis o de pago | **Gratis** (no se puede pasar a pago después) | igual |
| Declaraciones | Marcar las dos: cumple las *Políticas del programa para desarrolladores* y las *leyes de exportación de EE. UU.* | igual |

**Por qué es-419 y no es-ES.** El público es boliviano y los textos están en español neutro latinoamericano («celular»,
«campo», «lote»). `es-419` cubre a toda Latinoamérica y es la carpeta que lee `supply`. Si más adelante se quiere una
ficha para España, se agrega `es-ES` como traducción.

El nombre de la app en Play no se ata al paquete: el paquete queda fijado cuando se sube el **primer AAB** (paso 7).

## 3. Configura tu app (Contenido de la app), por app

Play Console → la app → **Panel** → **Configura tu app**, o **Política → Contenido de la app** (*App content*). Cada
bloque se completa **dos veces**, uno por paquete.

### 3.1 Política de privacidad

URL: **`https://drones.agrocom.com.bo/privacidad`** (la misma para las dos apps).

Verificado el 2026-12-09: `/privacidad`, `/terminos`, `/soporte` y `/eliminar-cuenta` responden `200` en producción y
existen como rutas públicas en `agroya-web` (`routes/web.php`). La app las recibe del servidor (`lib/nucleo/legal/`) y las
enlaza en el registro.

> **BLOQUEANTE: la política publicada no coincide con lo que hace la app.** La versión `2026-3` (servida desde
> `lang/es/legal.php` de `agroya-web`) todavía dice que la app del operador **comparte su última posición con el cliente**
> durante el servicio, que hay un **botón de auxilio** que guarda la ubicación, y que el proveedor de mapas es
> **OpenStreetMap**. El código vigente usa **Google Maps** (`google_maps_flutter`, ADR 0032), la ubicación del teléfono
> **no sale del dispositivo** (`lib/nucleo/permisos/ubicacion_puntual.dart`) y no hay auxilio. Tampoco nombra a
> **Google (Firebase Cloud Messaging)** como proveedor de los avisos push. Google exige que la política coincida con lo
> declarado en Seguridad de los datos. Además, la sección «Contacto y datos del titular» sale **sin correo ni teléfono**:
> faltan `LEGAL_CONTACTO_CORREO` (debe ser `developeragrocom@gmail.com`), `LEGAL_CONTACTO_TELEFONO` y
> `LEGAL_CONTACTO_WHATSAPP` en el `.env` de producción. La corrección está en un **PR en borrador de `agroya-web`**
> (nueva versión de la política). **Sigue siendo bloqueante hasta que esa versión esté publicada** en
> `https://drones.agrocom.com.bo/privacidad`: no se envía ninguna de las dos apps a revisión antes.

### 3.2 Acceso a la app (credenciales para el revisor)

Las dos apps exigen iniciar sesión y una cuenta aprobada por un administrador: sin credenciales el revisor vería una app
casi vacía. Se elige **«Todas las funciones o algunas de ellas están restringidas»** y se cargan instrucciones.

Google pide credenciales siempre disponibles, reutilizables, que no venzan, que funcionen desde cualquier lugar y que no
pidan un código de verificación ([Detalles de acceso](https://support.google.com/googleplay/android-developer/answer/15748846),
citado en `tiendas-y-privacidad.md` §1.10).

1. **Crear las cuentas de revisión en producción** (no se escriben contraseñas en este repo):
   ```bash
   docker compose exec app php artisan agroya:cuentas-demo \
     --telefono-cliente=<teléfono> --telefono-operador=<teléfono> \
     --correo-cliente=<correo del equipo> --correo-operador=<correo del equipo>
   ```
   Crea, aprobadas y «verificadas por la oficina», **una cuenta de cliente** (con un terreno y una solicitud abierta) y
   **una de proveedor independiente** para la app operador (con un dron aprobado). Usuarios con prefijo `demo.`; las
   contraseñas se muestran **una sola vez**: guárdalas en el gestor de contraseñas. Las cuentas son visibles como
   cualquier otra (decisión del dueño, 2026-12-04).
2. Cada app lleva **solo su cuenta**: el login rechaza una cuenta del otro tipo (`tipo_de_cuenta_incorrecto`).
3. Texto para el campo de instrucciones (en inglés, como pide Google):

   **Cliente:**
   > AgroYa connects farmers in Bolivia with drone operators for crop spraying. Sign in with the username and password
   > below; no verification code is required to sign in. This review account is already approved by an administrator
   > (new accounts stay "pending" until Agrocom verifies the person's selfie and ID). There are no payments in the app.
   > The account has a property and an open spraying request. Account deletion: Profile > Privacy and data > Delete my
   > account (please create a new account to test it, so the review account is kept). Report and block: inside any chat.
   > Support: https://drones.agrocom.com.bo/soporte · developeragrocom@gmail.com

   **Operador:**
   > AgroYa Operador is the app for drone operators. Sign in with the username and password below; no verification code
   > is required. The account is an approved independent provider with an approved drone, so it can see open requests on
   > the map and make offers. There are no payments in the app. Account deletion: Profile > Privacy and data > Delete my
   > account (please use a new account to test it). Report and block: inside any chat.
   > Support: https://drones.agrocom.com.bo/soporte · developeragrocom@gmail.com

### 3.3 Anuncios

**«No, mi app no contiene anuncios».** Verificado: `pubspec.yaml` no tiene ningún SDK de anuncios, y el manifest fusionado
de los dos flavors (`build/app/intermediates/merged_manifests/<flavor>Debug/`) no declara `com.google.android.gms.permission.AD_ID`.

### 3.4 Clasificación del contenido (cuestionario IARC)

Correo de contacto para IARC: `developeragrocom@gmail.com`. Categoría: **«Todos los demás tipos de apps»** (no es juego, ni
red social, ni app de referencia). Respuestas sugeridas, iguales para las dos apps:

| Pregunta | Respuesta | Motivo |
|---|---|---|
| Violencia, sangre, miedo | No | |
| Contenido sexual o desnudez | No | |
| Lenguaje soez | No | El chat lo escriben los usuarios; ver «interacción» |
| Drogas, alcohol, tabaco | No | Los agroquímicos no son sustancias controladas en este sentido |
| Apuestas o juegos de azar, simulados o reales | No | |
| ¿Los usuarios pueden interactuar o intercambiar contenido? | **Sí** | Chat 1:1 entre cliente y operador, con fotos |
| ¿Comparte la ubicación física actual del usuario con otros usuarios? | **No** | La ubicación del teléfono no sale del dispositivo. El cliente marca a mano el punto de su propiedad, que ven los operadores |
| ¿Permite compras de bienes digitales? | No | |
| ¿Navegación web sin restricciones? | No | Solo abre las páginas legales y de soporte |

Resultado esperado: una clasificación general con el descriptor «Los usuarios interactúan»; el resultado exacto se ve al
enviar el cuestionario (**a confirmar**). Si sale más alto, se acepta: la app es para adultos igual.

### 3.5 Público objetivo y contenido

- Grupos de edad: **solo «18 años o más»**. No marcar ningún grupo menor: así no aplica la política de Familias.
- ¿Atrae a niños sin intención? **No.**
- Las apps exigen declarar la mayoría de edad en el registro, y los términos fijan la edad mínima en 18 años.

### 3.6 Apps de noticias, de salud y gubernamentales

- **Apps de noticias:** No.
- **Apps de salud** (*Health apps*): No tiene funciones de salud.
- **Apps gubernamentales:** No. Agrocom es una empresa privada.

### 3.7 Funciones financieras

**«Mi app no ofrece ninguna función financiera».** Verificado en el código: no hay SDK de pagos ni compras dentro de la
app (`pubspec.yaml` sin `in_app_purchase`, Stripe ni similares). La app muestra el **monto acordado** (hectáreas por precio,
calculado por el servidor) como monto a pagar **fuera de la app** (`CLAUDE.md`, «Sin cobro en la app»). Mostrar un
precio negociado entre las partes no es un servicio financiero.

### 3.8 ID de publicidad

**«No, mi app no usa el ID de publicidad».** Ni la app ni sus librerías declaran `AD_ID` (manifest fusionado). Si algún
día se agrega Firebase Analytics u otro SDK que lo use, hay que cambiar esta respuesta y la de Seguridad de los datos.

### 3.9 Seguridad de los datos (Data Safety), por app

Reglas de Google ([Data safety](https://support.google.com/googleplay/android-developer/answer/10787469), 2026-12-09):
«recoger» es **enviar fuera del dispositivo**, incluso lo que envían las librerías; lo que se procesa **solo en el
dispositivo no se declara**; los **proveedores de servicios** que tratan datos por cuenta de Agrocom y las transferencias
que el usuario inicia o espera **no cuentan como compartir**.

Lo que se revisó en el código (rama `develop`, 2026-12-09):

| Componente | Qué hace con datos | Fuente |
|---|---|---|
| Registro | Cliente: nombre, usuario, contraseña, teléfono, correo; opcional razón social, NIT y contacto con cargo. Operador: nombres, apellidos, **documento de identidad**, **fecha de nacimiento**, teléfono, correo; opcional razón social y NIT | `lib/cliente/acceso/data/acceso_red.dart`, `lib/operador/acceso/data/acceso_proveedor_red.dart` |
| Verificación | Selfie con la cámara e imagen del documento, solo por HTTPS; no se guardan en el teléfono | `lib/cliente/verificacion/`, `lib/nucleo/camara/selector_imagen.dart` |
| Fotos | Perfil, terreno, dron, chat y adjuntos de soporte; cámara o selector de fotos del sistema (sin `READ_MEDIA_*`) | `lib/nucleo/camara/` |
| Propiedad (cliente) | El **punto** que el cliente marca en el mapa (`geometria` `Point`) se envía al servidor y lo ven los operadores antes de ofertar | `lib/cliente/propiedades/data/propiedades_red.dart` |
| Ubicación del teléfono | Solo «Usar mi ubicación» para centrar el mapa; **no se envía ni se guarda** | `lib/nucleo/permisos/ubicacion_puntual.dart` |
| Chat, ofertas, calificaciones, reclamos, tickets | Contenido que el usuario escribe; va al servidor | `lib/cliente/chat/`, `lib/nucleo/reclamos/`, `lib/nucleo/soporte/` |
| Sesión | `uuid_dispositivo` (generado por la app) y el token de sesión | `lib/nucleo/auth/dispositivo_store.dart` |
| Push | `firebase_messaging`: token FCM registrado en `POST /api/dispositivos`; Firebase usa además su ID de instalación | `lib/nucleo/notificaciones/push/` |
| Google Maps | El SDK de Maps recoge por su cuenta metadatos del dispositivo, IP, un identificador seudónimo, fallos del SDK y eventos de interacción con el mapa ([declaración de Google](https://developers.google.com/maps/documentation/android-sdk/play-data-disclosure)) | `google_maps_flutter` |
| Biometría | `local_auth`: desbloquea el token guardado; la huella o el rostro **no salen del teléfono** | `lib/nucleo/auth/biometria.dart` |
| Analíticas y fallos | **No hay** Firebase Analytics, Crashlytics, Sentry ni similares | `pubspec.yaml` |

**Respuestas generales (las dos apps):**

| Pregunta | Respuesta |
|---|---|
| ¿La app recoge o comparte alguno de los tipos de datos requeridos? | **Sí** |
| ¿Todos los datos se cifran en tránsito? | **Sí**. HTTPS obligatorio en release (`network_security_config.xml`, `usesCleartextTraffic="false"`); el tiempo real va por WebSocket con `wss` (`lib/nucleo/entorno/config_reverb.dart` solo admite `ws` en el entorno local) |
| ¿Ofreces una forma de pedir que se borren los datos? | **Sí**. En la app (Perfil → Privacidad y datos → Eliminar mi cuenta) y en la web |
| ¿La app permite crear cuentas? | **Sí**, con usuario y contraseña |
| Enlace para eliminar la cuenta | **`https://drones.agrocom.com.bo/eliminar-cuenta`** |
| ¿Se pueden borrar datos sin eliminar la cuenta? | Opcional. Sí para fotos de perfil y propiedades; si no se quiere detallar, responder No |
| Datos compartidos con terceros | **Ninguno** como «compartir»: lo que ve la contraparte lo inicia el usuario al ofertar o adjudicar, y Google (Maps, FCM) y el alojamiento actúan como proveedores de servicios. Ver la nota de Maps abajo |

**Eliminación de cuenta: no es bloqueante, está hecha.** Google la exige si la app permite crear cuentas: una opción
dentro de la app y un enlace web que nombre la app como aparece en Play y que no obligue a reinstalar
([Eliminación de cuenta](https://support.google.com/googleplay/android-developer/answer/13327111), 2026-12-09). Las dos
existen: en la app (`lib/nucleo/auth/cuenta/`, `POST /api/cuenta/eliminacion`, con código y 7 días de arrepentimiento) y
en `https://drones.agrocom.com.bo/eliminar-cuenta`, que nombra «AgroYa (cliente) y AgroYa Operador, de Agrocom». Lo que se
conserva (selfie y documento 90 días o 12 meses, registro antifraude, servicios anonimizados) está declarado en
`eliminacion_de_cuenta.md` y en la política; Google lo admite por seguridad y prevención de fraude, siempre que se diga.

#### Tabla de la app cliente (`com.agrocom.agroya.cliente`)

| Categoría de Play → tipo | ¿Recoge? | ¿Comparte? | ¿Opcional? | Propósitos |
|---|---|---|---|---|
| Ubicación → **Ubicación precisa** | Sí: el punto de la propiedad que marca el cliente | No | No (sin propiedad no se publica) | Funcionalidad de la app |
| Ubicación → Ubicación aproximada | No (la del teléfono se usa solo en el dispositivo) | | | |
| Información personal → Nombre | Sí | No | No | Funcionalidad, Gestión de la cuenta, Prevención de fraude y seguridad |
| Información personal → Dirección de correo electrónico | Sí | No | No | Funcionalidad, Gestión de la cuenta, Comunicaciones del desarrollador |
| Información personal → ID de usuario | Sí (usuario) | No | No | Gestión de la cuenta |
| Información personal → Número de teléfono | Sí | No | No | Funcionalidad, Gestión de la cuenta |
| Información personal → Otra información | Sí: NIT y razón social (opcional), número de documento si la verificación lo pide | No | Sí | Funcionalidad, Prevención de fraude |
| Fotos y videos → Fotos | Sí: selfie, documento, foto de perfil, fotos del terreno, fotos del chat | No | No (selfie y documento para operar) | Funcionalidad, Prevención de fraude y seguridad |
| Mensajes → Otros mensajes en la app | Sí: chat, reclamos y tickets de soporte | No | Sí | Funcionalidad |
| Actividad en la app → Otro contenido generado por el usuario | Sí: solicitudes, ofertas, calificaciones | No | No | Funcionalidad |
| Actividad en la app → Interacciones con la app | Sí, por el SDK de Google Maps (paneo y zoom) | No | No | Analíticas (las usa Google para su servicio) |
| Información y rendimiento de la app → Registros de fallos, Diagnóstico | Sí, por el SDK de Google Maps (solo fallos del SDK y metadatos) | No | No | Analíticas |
| Dispositivo u otros IDs | Sí: `uuid_dispositivo`, **token FCM de los avisos push**, ID de instalación de Firebase, identificador seudónimo de Maps | No | No | Funcionalidad (avisos push), Gestión de la cuenta, Prevención de fraude y seguridad |
| Información financiera, Salud, Contactos, Calendario, Audio, Archivos, Historial web, Apps instaladas | No | | | |

#### Tabla de la app operador (`com.agrocom.agroya.operador`)

| Categoría de Play → tipo | ¿Recoge? | ¿Comparte? | ¿Opcional? | Propósitos |
|---|---|---|---|---|
| Ubicación → Ubicación precisa / aproximada | **No**: la del teléfono solo centra el mapa en el dispositivo | | | |
| Información personal → Nombre | Sí (nombres y apellidos) | No | No | Funcionalidad, Gestión de la cuenta, Prevención de fraude y seguridad |
| Información personal → Dirección de correo electrónico | Sí | No | No | Funcionalidad, Gestión de la cuenta, Comunicaciones del desarrollador |
| Información personal → ID de usuario | Sí | No | No | Gestión de la cuenta |
| Información personal → Número de teléfono | Sí | No | No | Funcionalidad, Gestión de la cuenta |
| Información personal → Otra información | Sí: **número de documento de identidad y fecha de nacimiento**; NIT y razón social opcionales; datos del dron | No | No (documento y fecha) | Funcionalidad, Prevención de fraude y seguridad |
| Fotos y videos → Fotos | Sí: selfie, cédula, fotos del dron, foto de perfil o logo, fotos del chat | No | No (selfie y cédula para operar) | Funcionalidad, Prevención de fraude y seguridad |
| Mensajes → Otros mensajes en la app | Sí: chat, reclamos y tickets | No | Sí | Funcionalidad |
| Actividad en la app → Otro contenido generado por el usuario | Sí: ofertas, notas de precio, calificaciones al cliente, motivos de rescisión | No | No | Funcionalidad |
| Actividad en la app → Interacciones con la app | Sí, por el SDK de Google Maps | No | No | Analíticas |
| Información y rendimiento de la app → Registros de fallos, Diagnóstico | Sí, por el SDK de Google Maps | No | No | Analíticas |
| Dispositivo u otros IDs | Sí: `uuid_dispositivo`, token FCM, ID de instalación de Firebase, identificador de Maps | No | No | Funcionalidad, Gestión de la cuenta, Prevención de fraude y seguridad |
| Información financiera, Salud, Contactos, Calendario, Audio, Archivos, Historial web, Apps instaladas | No | | | |

Notas sobre las tablas:

- **Biometría:** no se declara. `local_auth` compara la huella o el rostro en el sistema operativo y la app solo recibe
  «sí» o «no»; nada sale del teléfono. La selfie es una **foto** que revisa una persona, no un dato biométrico tratado
  (`tiendas-y-privacidad.md` §1.3).
- **SDK de Google Maps:** su declaración oficial lista lo que recoge, pero no dice si Google lo trata como proveedor o
  para sí («mantener y mejorar los servicios de Google»). Declararlo como **recogido** es lo prudente; si debe marcarse
  también como **compartido** queda **a confirmar** (la IP que recibe Google puede contar como «ubicación aproximada
  inferida por IP», también **a confirmar**). En la duda, declarar de más no tiene sanción; declarar de menos sí.
- **Avisos push en las dos apps:** el cliente y el operador reciben notificaciones push por Firebase Cloud Messaging.
  Las dos registran el token FCM en `POST /api/dispositivos` (`lib/nucleo/notificaciones/push/`), y se declara en
  «Dispositivo u otros IDs». El contenido de la notificación (aviso de oferta, mensaje o solicitud) lo arma el servidor
  con datos que ya se declararon; FCM actúa como proveedor de servicios, no como tercero con quien se comparte. Los
  avisos no son publicidad: el propósito es «Funcionalidad de la app», no «Comunicaciones del desarrollador» ni
  «Publicidad o marketing».
- **Retención:** ninguna pregunta de Play pide plazos, pero la política debe decirlos y ya están en
  `eliminacion_de_cuenta.md`.

### 3.10 Declaraciones de permisos

Permisos del manifest fusionado (`build/app/intermediates/merged_manifests/<flavor>Debug/`, compilado el 2026-12-08;
conviene repetirlo con el AAB de release antes de enviar):

| Permiso | Cliente | Operador | Lo aporta | ¿Formulario o video en Play? |
|---|---|---|---|---|
| `INTERNET`, `ACCESS_NETWORK_STATE`, `WAKE_LOCK`, `VIBRATE` (solo operador), `c2dm.RECEIVE`, `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | sí | sí | app, `connectivity_plus`, Firebase, `flutter_local_notifications` | No: permisos normales |
| `CAMERA` | sí | sí | `main` | No hay formulario. Se pide en contexto con el motivo explicado |
| `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | sí | sí | `cliente` / `operador` | **No**, porque es solo **en primer plano**. El formulario y el video de ubicación son para `ACCESS_BACKGROUND_LOCATION`, que no se declara ([Permisos de ubicación](https://support.google.com/googleplay/android-developer/answer/9799150)) |
| `POST_NOTIFICATIONS` | **sí** (lo habilita un PR aparte; hoy se quita) | sí | `cliente` / `operador` | No hay formulario. Es permiso de ejecución desde Android 13 |
| `USE_BIOMETRIC`, `USE_FINGERPRINT` | sí | sí | `local_auth` | No |
| `ACCESS_BACKGROUND_LOCATION` | no | no | | Formulario y video. **No aplica** |
| `FOREGROUND_SERVICE_*` | no | no | | Formulario con descripción, impacto y video si existiera ([Tipos de servicio en primer plano](https://support.google.com/googleplay/android-developer/answer/13392821)). Ver la observación de abajo |
| `USE_FULL_SCREEN_INTENT` | no | no | | Declaración desde Android 14. **No aplica**: la «alarma» es una pantalla dentro de la app con la app al frente |
| `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` | no | no | | Declaración. **No aplica** |
| `READ_MEDIA_IMAGES` / `READ_MEDIA_VIDEO` / `READ_EXTERNAL_STORAGE` | no | no | | Declaración de fotos y videos. **No aplica**: se usa el selector de fotos del sistema |

**Justificaciones redactadas** (para los textos de propósito y por si un revisor pregunta):

- **Cámara:** «AgroYa usa la cámara para tomar la selfie y la foto de tu documento que verifican tu identidad, y para
  fotografiar el terreno, el dron o lo que compartes en el chat. Las fotos de verificación solo las ve el personal
  autorizado de Agrocom.»
- **Ubicación mientras se usa la app:** «AgroYa usa tu ubicación solo cuando tocas "Usar mi ubicación", para centrar el
  mapa. La posición se usa en tu teléfono: no se envía a Agrocom ni a la otra parte, y no se usa en segundo plano. Con
  la ubicación aproximada funciona igual.»
- **Notificaciones (operador):** «Te avisamos cuando hay una solicitud nueva que coincide con tus avisos, una oferta o un
  mensaje. Puedes desactivarlas cuando quieras.»
- **Notificaciones (cliente):** «Te avisamos cuando un operador acepta tu precio o te hace una oferta, cuando recibes un
  mensaje y cuando cambia el estado de tu trabajo. Puedes desactivarlas cuando quieras; la app funciona igual.»

> **Observación (posible bloqueo, a confirmar): servicio de ubicación en primer plano en el operador.** El manifest
> fusionado del **operador** incluye `com.baseflow.geolocator.GeolocatorLocationService` con
> `android:foregroundServiceType="location"` (lo aporta el plugin `geolocator`). El cliente lo quita con
> `tools:node="remove"`; el operador no. La app no lo usa y no declara `FOREGROUND_SERVICE_LOCATION`, pero con
> `targetSdk` 36 Play pide declarar los tipos de servicio en primer plano que aparecen en el manifest, con un **video**.
> Si Play Console lo pide al subir el AAB, la salida correcta es **quitar el servicio también del operador** (la misma
> línea que tiene `android/app/src/cliente/AndroidManifest.xml`) en un PR aparte, no declararlo. `docs/seguridad/permisos.md`
> dice que no hay servicio en primer plano, así que el manifest está desalineado con el documento.

> **Avisos push del cliente (decidido: sí).** El cliente tendrá notificaciones push. Hoy
> `android/app/src/cliente/AndroidManifest.xml` quita `POST_NOTIFICATIONS` con `tools:node="remove"`; un PR aparte lo
> habilita, con la explicación previa al permiso y la actualización de `docs/seguridad/permisos.md`. **El AAB del
> cliente que se envíe a revisión debe incluir ese cambio**: si no, en Android 13+ los avisos no se muestran y la
> declaración queda desalineada con el manifest.

### 3.11 Requisito de nivel de API

Desde el **31 de agosto de 2026**, las apps nuevas y las actualizaciones deben apuntar a **Android 16 (API 36)**
([Requisito de nivel de API objetivo](https://support.google.com/googleplay/android-developer/answer/11926878),
2026-12-09). El build usa `targetSdk = flutter.targetSdkVersion`, que hoy resuelve a **36** (manifest fusionado) y
`minSdk = 29`: cumple. Si se actualiza Flutter, verificar que no baje.

## 4. Ficha de Play Store, por app

Play Console → la app → **Crecer usuarios → Presencia en Play Store → Ficha principal de Play Store** (*Main store
listing*). Los textos están en `fastlane/metadata/android-<app>/es-419/`; se copian a mano la primera vez o los sube
`supply` (paso 10).

| Campo | Límite | Cliente | Operador |
|---|---|---|---|
| Nombre | 30 | `AgroYa` (6) | `AgroYa Operador` (15) |
| Descripción breve | 80 | `short_description.txt` (77) | `short_description.txt` (76) |
| Descripción completa | 4000 | `full_description.txt` (2300) | `full_description.txt` (2325) |
| Notas de la versión | 500 | `changelogs/default.txt` (193) | `changelogs/default.txt` (212) |

Los conteos se midieron con `wc -m` (caracteres, no bytes). Los textos describen lo que la app hace hoy según `lib/`,
sin superlativos, sin «contrato» (decisión legal: se dice «trabajo») y sin «verificado» aplicado al teléfono.

**Categoría y etiquetas** (*Configuración de la tienda*):

- Categoría sugerida para las dos: **Empresa** (*Business*). Alternativa: **Productividad**. No hay categoría
  «Agricultura» en Play.
- Etiquetas: se eligen de la lista que ofrece Play (hasta 5). Sugeridas, si están en la lista: «Agricultura»,
  «Servicios», «Pequeñas empresas», «Mercado» (**a confirmar** cuáles existen).

**Datos de contacto** (obligatorio el correo):

- Correo: **`developeragrocom@gmail.com`** (correo público de contacto de Agrocom, el mismo en las dos apps).
- Teléfono: opcional; el mismo que se configure en `LEGAL_CONTACTO_TELEFONO`.
- Sitio web: `https://drones.agrocom.com.bo/soporte`.

### 4.1 Recursos gráficos

Requisitos ([Recursos gráficos](https://support.google.com/googleplay/android-developer/answer/9866151), 2026-12-09), y
resumen en `fastlane/metadata/android-<app>/es-419/images/README.md`:

| Recurso | Requisito | De dónde sale |
|---|---|---|
| Ícono | 512 × 512, PNG de 32 bits con alfa, ≤ 1024 KB | Del ícono de 1024 de iOS de cada flavor (abajo) |
| Gráfico de funciones | 1024 × 500, JPEG o PNG de 24 bits sin alfa | Hay que diseñarlo (no existe en el repo) |
| Capturas de teléfono | 2 a 8; lados entre 320 y 3840 px; lado largo ≤ 2,3 × el corto. Para promoción: 4 o más en 9:16 de 1080 × 1920 o más | Recorrido demo (abajo) |
| Capturas de tableta | Opcionales; si se suben, al menos 4, lados entre 1080 y 7680 px | No se recomiendan para el lanzamiento |

**Ícono.** Las fuentes de mayor resolución del repo son
`ios/Runner/Assets.xcassets/AppIcon-cliente.appiconset/AppIcon-cliente-1024x1024@1x.png` y
`ios/Runner/Assets.xcassets/AppIcon-operador.appiconset/AppIcon-operador-1024x1024@1x.png` (sin canal alfa). En Android
el launcher solo tiene PNG por densidad (`android/app/src/<flavor>/res/mipmap-*`), demasiado chicos. Para Play:

```bash
python3 -c "from PIL import Image; Image.open('ios/Runner/Assets.xcassets/AppIcon-cliente.appiconset/AppIcon-cliente-1024x1024@1x.png').convert('RGBA').resize((512,512), Image.LANCZOS).save('/tmp/play-icono-cliente.png')"
```

(Requiere Pillow. Sin Pillow: `sips -z 512 512 <origen> --out <destino>`, que deja el PNG sin alfa; Play suele
aceptarlo, pero su especificación pide 32 bits.) Play redondea las esquinas y agrega la sombra: el ícono se sube cuadrado.

**Gráfico de funciones.** Sugerencia: fondo del color de marca, el logo horizontal (`assets/marca/agroya-logo-horizontal.png`
es chico: pedir el original vectorial o usar `assets/marca/agroya-simbolo.svg`) y una frase corta («Fumigación con drones:
publica y recibe ofertas» / «Ofrece tu servicio de fumigación con drones»). Sin texto en los bordes: Play puede recortar.

**Capturas.** Contenido sugerido (4 a 6 por app), en este orden:

| # | Cliente | Operador |
|---|---|---|
| 1 | Inicio con la solicitud en curso | Mapa de solicitudes abiertas |
| 2 | Publicar solicitud (hectáreas, cultivo, precio por hectárea) | Detalle de una solicitud con fotos del terreno |
| 3 | Comparador de ofertas | Ofertar o contraofertar con la nota de precio |
| 4 | Chat con el operador | Chat con el cliente |
| 5 | Trabajo en marcha con el monto acordado | Mis trabajos adjudicados |
| 6 | Propiedades en el mapa | Avisos y disponibilidad |

Tres maneras de producirlas (no se ejecutan como parte de esta guía):

1. **Recorrido de capturas que ya existe (recomendado para empezar).** `integration_test/cliente_capturas_test.dart` y
   `operador_capturas_test.dart` recorren la app con datos demo y `tool/capturar_pantallas.sh` toma cada pantalla con
   `xcrun simctl io` (`docs/gestion/recorrido-visual.md`). Salen del simulador de iOS: sirven como borrador y para
   elegir pantallas, pero en Play conviene que se vea Android (barra de estado, botones). La relación del iPhone 17 Pro
   (≈ 2,17) entra en el límite de 2,3, pero no en el 9:16 que pide la promoción.
2. **Maestro sobre un emulador Android 9:16 contra la API local con datos demo.** En esta máquina no hay emulador
   Android (`docs/gestion/informe-avance.md`): crear un AVD de **1080 × 1920** (por ejemplo el perfil «Pixel 2» o un
   hardware a medida), arrancar la API (`docker compose up -d` en `agroya-web`), sembrar el `DemoSeeder` y compilar el
   flavor con `config/env.local.json` apuntando a `http://10.0.2.2:8000`. Flujo propuesto, uno por app, en una carpeta
   fuera del repo (por ejemplo el scratchpad):
   ```yaml
   # capturas-cliente.yaml
   appId: com.agrocom.agroya.cliente
   ---
   - launchApp: { clearState: true }
   - tapOn: "Ingresar"            # textos reales: revisar la portada
   - tapOn: "Usuario"
   - inputText: "agro.sanrafael"
   - tapOn: "Contraseña"
   - inputText: "0000"
   - tapOn: "Ingresar"
   - waitForAnimationToEnd
   - takeScreenshot: 1_inicio
   - tapOn: "Solicitar"
   - waitForAnimationToEnd
   - takeScreenshot: 2_publicar
   # ... comparador, chat, trabajo en marcha
   ```
   ```bash
   ~/.maestro/bin/maestro test capturas-cliente.yaml   # deja 1_inicio.png, 2_publicar.png...
   ```
   Para el operador, el mismo esquema con `appId: com.agrocom.agroya.operador` y `carlos.mamani`. Antes de capturar:
   modo claro, hora fija en la barra de estado (`adb shell settings put global sysui_demo_allowed 1` y el modo demo de
   la barra) y sin datos reales de nadie. Las cuentas demo son ficticias, pero revisar que ningún nombre o teléfono de
   las capturas sea de una persona real.
3. **Agente `qa-visual`** del repo (`.claude/agents/qa-visual.md`), que ya tiene en su alcance «producir las capturas de
   las fichas de tienda»: se le pide el recorrido de la tabla de arriba en el emulador de 1080 × 1920 con datos demo, y
   que guarde las PNG en `fastlane/metadata/android-<app>/es-419/images/phoneScreenshots/` si se decide versionarlas.

## 5. Países y regiones

Play Console → **Producción** (y cada pista de prueba) → **Países o regiones**. Propuesta: **solo Bolivia** para el
lanzamiento, porque el catálogo de ubicaciones, los departamentos y el soporte son de Bolivia.
**Pregunta para el usuario:** ¿solo Bolivia, o también países vecinos donde operen clientes (Paraguay, Perú)?

## 6. Pistas: interna → cerrada (12 testers, 14 días) → producción

| Pista | Para qué | Quién |
|---|---|---|
| **Prueba interna** | Primer AAB de cada app; probar la build firmada por Play y que la clave de Maps funcione con el SHA-1 de Play | Hasta 100 personas, por lista de correos. Disponible en minutos |
| **Prueba cerrada** | **Obligatoria** (cuenta personal, paso 1): al menos 12 testers inscritos 14 días seguidos, por app. Sirve además de beta con clientes y operadores reales | Grupo de Google o lista de correos |
| **Producción** | Se habilita solo después de que Google aprueba la solicitud de acceso. Lanzamiento con **rollout escalonado**: por ejemplo 10 % → 50 % → 100 %, mirando fallos y reseñas en cada salto | Todos en los países elegidos |

### 6.1 Prueba cerrada y acceso a producción (paso obligatorio, por app)

Requisitos ([Requisitos de prueba para cuentas personales nuevas](https://support.google.com/googleplay/android-developer/answer/14151465),
consultado el 2026-12-09):

- Al pedir producción tiene que haber **al menos 12 testers inscritos**, y cada uno **inscrito sin interrupción durante
  los 14 días anteriores**. Quien se da de baja antes no cuenta; si se da de baja y vuelve, sus 14 días empiezan de nuevo.
- La **prueba interna no cuenta**: solo la pista cerrada.
- Se cumple **por app**: AgroYa y AgroYa Operador tienen cada una su prueba cerrada, sus 12 testers y su solicitud.
  Un mismo tester puede estar en las dos, pero conviene que use cada app con una cuenta de su tipo.

**Reclutar a los testers.** Lo más simple es un **Grupo de Google** por app (por ejemplo `agroya-testers` y
`agroya-operador-testers`): en la pista cerrada se agrega el grupo y quien entra al grupo queda habilitado, sin volver a
tocar Play Console. La alternativa es una **lista de correos** (Testers → Crear lista de correos), con las cuentas de
Google de cada persona. Candidatos: productores y encargados de campo que ya trabajan con Agrocom para el cliente;
operadores propios, independientes y dueños de drones para el operador; personal de Agrocom en las dos. **Invitar a 15 o
más**, no 12 justos: si uno se da de baja en el día 10, la cuenta vuelve a empezar.

Cada tester debe: (1) estar en el grupo o en la lista con la cuenta de Google de su teléfono; (2) abrir el **enlace de
inscripción** de la pista cerrada (Play Console → Prueba cerrada → Testers → «Copiar enlace») y tocar «Convertirse en
tester»; (3) instalar la app desde Play con ese mismo usuario; (4) **no darse de baja en 14 días**. Se le explica por
escrito que la prueba dura dos semanas y que, aunque deje de usar la app, no debe salir del programa. Necesita una cuenta
de AgroYa aprobada para ver algo útil: las crea la oficina (o se registran y se aprueban en el día).

**Solicitar acceso a producción.** Pasados los 14 días con 12 o más inscritos: Play Console → la app → **Panel** →
**Solicitar acceso a producción** (*Apply for production*). El cuestionario tiene tres partes:

1. **Sobre la prueba cerrada:** qué tan fácil fue reclutar testers, cómo usaron la app (si probaron todas las funciones y
   si el uso se parece al de producción) y qué comentarios hubo y cómo se juntaron.
2. **Sobre la app:** público objetivo, para qué sirve y un rango estimado de instalaciones del primer año (no cambia la
   visibilidad).
3. **Preparación para producción:** qué se cambió por la prueba y cómo se decidió que estaba lista.

Si se descarta o se sale de una página sin «Siguiente», se pierde lo escrito: conviene redactarlo antes. Google responde
por correo, **normalmente en 7 días o menos**; si pide más prueba, la pista cerrada sigue abierta. Para tener qué
responder: anotar durante la prueba los comentarios de los testers (un formulario o un grupo de WhatsApp), los
cambios hechos y las versiones subidas.

**Calendario sugerido** (las dos apps en paralelo; «día 0» es el día en que la prueba interna queda aprobada):

| Día | Qué |
|---|---|
| Antes del día 0 | Formar los grupos de Google y confirmar a 15 o más testers por app; crear sus cuentas de AgroYa |
| 0 | Prueba interna lista (paso 7). **Ese mismo día** se crea la prueba cerrada, con el mismo AAB, los países y el grupo de testers, y se envía a revisión |
| 1 a 3 | Google revisa la pista cerrada (plazo aproximado: la primera revisión de una app puede tardar más). Se manda el enlace de inscripción a todos |
| 3 | Fecha objetivo: 12 o más inscritos. Desde el último que completa los 12, corren los 14 días |
| 3 a 17 | Prueba. Versiones nuevas en la misma pista cerrada si hacen falta (subir una versión no da de baja a los testers). Revisar cada pocos días que nadie se haya dado de baja |
| 17 | Solicitar acceso a producción con el cuestionario |
| 17 a 24 | Revisión de Google (normalmente 7 días o menos) |
| ≈ 24 | Producción con rollout escalonado |

Para un marketplace de dos lados, conviene que las dos pruebas cerradas coincidan: los clientes publican y los
operadores ofertan sobre las mismas solicitudes.

El rollout lo automatiza `fastlane` (lanes `subir_interna`, `promover_produccion` y `ampliar_produccion`, que prepara el
PR de `feature/release-tiendas`); la primera vez se puede hacer a mano desde Play Console.

## 7. El primer AAB, a mano

La API de Play **no crea apps** ni acepta el primer AAB de una app sin ficha: el primero de **cada** app se sube a mano.

1. Compilar el AAB de release firmado de cada flavor (`docs/seguridad/firma-release.md`), con
   `config/env.produccion.json`.
2. Play Console → la app → **Pruebas → Prueba interna → Crear versión**.
3. En **Firma de apps de Google Play**, aceptar que Google administre la clave de firma (es obligatorio con AAB).
4. Subir el AAB; nombre de versión `X.Y.Z (N)`; notas de `changelogs/default.txt`.
5. **Revisar versión** → **Iniciar lanzamiento en la prueba interna**. Repetir con la otra app.

Desde ahí, las siguientes versiones las sube el CI con la cuenta de servicio.

## 8. Play App Signing y huellas SHA

**Una sola clave de subida para las dos apps.** Google firma lo que se distribuye con su propia clave de firma (una por
app); nosotros firmamos el AAB con la **clave de subida**, que puede ser la misma para AgroYa y AgroYa Operador. Es la
que describe `docs/seguridad/firma-release.md` (`AGROCOM_KEYSTORE_*`). No usar la de AccesoQR. Si se pierde, se pide el
restablecimiento en **Integridad de la app → Firma de apps → Solicitar restablecimiento de la clave de subida**.

**Dónde están las huellas.** Play Console → la app → **Probar y publicar → Configuración → Integridad de la app → Firma
de apps** (*App integrity → App signing*). Hay dos certificados: **el de firma de apps** (de Google, distinto por app) y
**el de subida** (el nuestro, igual en las dos). Cada uno muestra **SHA-1** y **SHA-256**.

**Clave de Google Maps** (`docs/seguridad/claves-google-maps.md`): Google Cloud → APIs y servicios → Credenciales → la
clave de Android → *Restricciones de aplicación: apps para Android* → agregar, **por cada paquete**:

| Paquete | SHA-1 a registrar |
|---|---|
| `com.agrocom.agroya.cliente` | SHA-1 de **firma de apps** de AgroYa (Play) y SHA-1 de **subida** |
| `com.agrocom.agroya.operador` | SHA-1 de **firma de apps** de AgroYa Operador (Play) y SHA-1 de **subida** |

Sin el SHA-1 de Play, el mapa funciona en el build local pero **queda en blanco** en lo que se instala desde Play. El de
subida sirve para probar el AAB firmado antes de subirlo. Maps solo usa SHA-1; el SHA-256 no hace falta ahí.

**Firebase.** La app no usa `google-services.json` ni el plugin de Gradle: las opciones de Firebase entran por
`--dart-define` (`FIREBASE_*` en `config/env.*.json`), y solo se usa Cloud Messaging, que **no necesita** huellas SHA.
Registrarlas en Firebase (Configuración del proyecto → tus apps de Android → *Agregar huella digital*, el SHA-1 y el
SHA-256 de firma de apps de cada paquete) no hace daño y queda listo si algún día se agrega App Check o Auth; no es
requisito para publicar.

## 9. Cuenta de servicio para el CI (permisos mínimos)

Mismo procedimiento que AccesoQR, con permisos más acotados.

**Google Cloud:**

1. [console.cloud.google.com](https://console.cloud.google.com) con la cuenta dueña de Play Console. Usar el proyecto de
   publicación existente o uno nuevo (por ejemplo `agroya-publicacion`).
2. **APIs y servicios → Biblioteca → Google Play Android Developer API → Habilitar** (si ya está, sigue).
3. **IAM y administración → Cuentas de servicio → Crear cuenta de servicio**: `publicador-agroya`. **Sin roles de
   Cloud** (no hacen falta: los permisos se dan en Play Console).
4. La cuenta → **Claves → Agregar clave → Crear clave nueva → JSON**. Copiar el correo `...@...iam.gserviceaccount.com`.

**Play Console:**

1. **Usuarios y permisos** (en la página principal, no dentro de una app) → **Invitar a usuarios nuevos** → el correo de
   la cuenta de servicio.
2. **Permisos de la cuenta: ninguno.** Nunca «Administrador».
3. **Permisos de la app → Agregar app**: solo **AgroYa** y **AgroYa Operador** (no AccesoQR). En cada una marcar solo:
   - **Lanzar apps en segmentos de prueba** (*Release apps to testing tracks*);
   - **Lanzar a producción, excluir dispositivos y usar la firma de apps de Play** (*Release to production, exclude
     devices, and use Play App Signing*) **solo si** el CI va a promover a producción (lanes `promover_produccion` y
     `ampliar_produccion`). Si la promoción se hace a mano en Play Console, no se marca.
   - No marcar: ficha de la tienda, precios, respuestas a reseñas, datos financieros, administrar segmentos de prueba
     (las listas de testers se manejan a mano).

   Los nombres de los permisos en español son **a confirmar** (en AccesoQR se anotaron como «Publicar versiones» y
   «Administrar versiones de producción y pruebas»).
4. **Invitar usuario.** Puede tardar unos minutos (a veces horas) en activarse; un error de permisos en la primera subida
   suele ser eso.

**GitHub:** la clave JSON se guarda **en base64 y solo en el environment `tiendas`**, con el nombre de secret que fija
[`docs/seguridad/configurar-tiendas.md`](../seguridad/configurar-tiendas.md):

```bash
base64 -i /ruta/clave.json | pbcopy
```

Después **borrar el `.json` del computador**: es una llave de publicación y nunca entra al repo ni a un prompt.

## 10. Conectar los metadatos con `supply`

Los metadatos de este PR siguen la estructura de `fastlane supply`:

```
fastlane/metadata/android-cliente/es-419/{title,short_description,full_description}.txt
fastlane/metadata/android-cliente/es-419/changelogs/default.txt
fastlane/metadata/android-cliente/es-419/images/README.md
fastlane/metadata/android-operador/es-419/...   (igual)
```

Hoy los lanes del `Fastfile` suben con `skip_upload_metadata`, `skip_upload_changelogs` y `skip_upload_images`. Para
que suban la ficha, en un PR aparte se pasa `metadata_path: "fastlane/metadata/android-#{flavor}"` a
`upload_to_play_store` y se quitan los `skip_*` que correspondan. `changelogs/default.txt` vale para cualquier
`versionCode`; para notas por versión se agrega `changelogs/<versionCode>.txt`. Las imágenes solo se suben si se
versionan con los nombres de `images/README.md`.

## 11. Lista de verificación final

### AgroYa (`com.agrocom.agroya.cliente`)

- [ ] Grupo de Google (o lista) con 15 o más testers de cliente confirmados (paso 6.1)
- [ ] App creada: es-419, app, gratis, declaraciones aceptadas
- [ ] Política de privacidad corregida **publicada** desde el PR de `agroya-web` (sin auxilio, sin ubicación del operador, Google Maps y FCM nombrados, contacto `developeragrocom@gmail.com`) y URL cargada
- [ ] Cuenta de revisión de cliente creada con `agroya:cuentas-demo`, probada en el AAB, instrucciones en inglés cargadas
- [ ] Anuncios: No
- [ ] Clasificación de contenido enviada
- [ ] Público objetivo: 18+
- [ ] Noticias, salud, gubernamental: No
- [ ] Funciones financieras: ninguna
- [ ] ID de publicidad: No
- [ ] AAB del cliente con `POST_NOTIFICATIONS` habilitado (PR aparte) y avisos push probados en Android 13+
- [ ] Seguridad de los datos con la tabla del cliente (incluye token FCM); enlace `/eliminar-cuenta`
- [ ] Ficha: nombre, descripciones, categoría, contacto `developeragrocom@gmail.com`
- [ ] Ícono 512, gráfico 1024 × 500, 4 o más capturas 9:16
- [ ] Países: decidido
- [ ] Primer AAB subido a mano a prueba interna; Play App Signing aceptado
- [ ] SHA-1 de firma de Play y de subida en la clave de Maps; mapa probado desde la instalación de Play
- [ ] Cuenta de servicio con permisos solo sobre esta app y la del operador
- [ ] Prueba cerrada creada el día en que pasa la interna; 12 o más inscritos 14 días seguidos
- [ ] Acceso a producción solicitado con el cuestionario y aprobado
- [ ] Producción con rollout escalonado

### AgroYa Operador (`com.agrocom.agroya.operador`)

- [ ] Grupo de Google (o lista) con 15 o más testers de operador confirmados (paso 6.1)
- [ ] App creada: es-419, app, gratis, declaraciones aceptadas
- [ ] Política de privacidad (la misma URL, ya publicada la corrección)
- [ ] Cuenta de revisión de proveedor creada, con dron aprobado; instrucciones en inglés cargadas
- [ ] Anuncios: No
- [ ] Clasificación de contenido enviada
- [ ] Público objetivo: 18+
- [ ] Noticias, salud, gubernamental: No
- [ ] Funciones financieras: ninguna
- [ ] ID de publicidad: No
- [ ] Seguridad de los datos con la tabla del operador (sin ubicación; con documento y fecha de nacimiento)
- [ ] Servicio de ubicación en primer plano de `geolocator` resuelto (quitado del manifest o declarado) si Play lo pide
- [ ] Ficha: nombre, descripciones, categoría, contacto `developeragrocom@gmail.com`
- [ ] Ícono 512, gráfico 1024 × 500, 4 o más capturas 9:16
- [ ] Países: decidido
- [ ] Primer AAB subido a mano a prueba interna; Play App Signing aceptado
- [ ] SHA-1 de firma de Play y de subida en la clave de Maps; mapa de solicitudes probado desde la instalación de Play
- [ ] Prueba cerrada creada el día en que pasa la interna; 12 o más inscritos 14 días seguidos
- [ ] Acceso a producción solicitado con el cuestionario y aprobado
- [ ] Producción con rollout escalonado

## 12. Pendientes y decisiones del usuario

**Bloqueantes antes de enviar a revisión:**

1. **Política de privacidad desalineada** (§3.1): la corrige un PR en borrador de `agroya-web` (`lang/es/legal.php`:
   quitar la ubicación del operador, el auxilio y OpenStreetMap; nombrar a Google Maps y Firebase Cloud Messaging;
   subir la versión legal). **Bloqueante hasta que la nueva versión esté publicada en producción.**
2. **Contacto vacío en producción** (§3.1): configurar `LEGAL_CONTACTO_CORREO=developeragrocom@gmail.com`, y
   `LEGAL_CONTACTO_TELEFONO` y `LEGAL_CONTACTO_WHATSAPP` si se publican.
3. **Prueba cerrada obligatoria** (§1 y §6.1): la cuenta es personal. Cada app necesita 12 o más testers inscritos 14
   días seguidos y la aprobación del acceso a producción: unas 3 a 4 semanas desde la prueba interna.
4. **Cuentas de revisión** (§3.2): correr `agroya:cuentas-demo` en producción y guardar las contraseñas.
5. **Push del cliente** (§3.10): el AAB del cliente debe incluir el PR que habilita `POST_NOTIFICATIONS`, alineado con
   lo declarado en Seguridad de los datos.

**A resolver en otro PR (pueden bloquear al subir el AAB):**

6. **Servicio en primer plano de `geolocator` en el operador** (§3.10): quitarlo con `tools:node="remove"` como en el
   cliente.
7. Texto de permiso de ubicación desactualizado: `permisosUbicacionQuienVe` en `lib/l10n/app_es.arb` dice «Solo en un
   auxilio la ve soporte de Agrocom», y no hay auxilio.

**Preguntas para el usuario:**

- ¿Países: solo Bolivia?
- ¿Quiénes son los 15 o más testers de cada app, y quién los coordina durante los 14 días?
- ¿El CI promueve a producción (permiso de producción para la cuenta de servicio) o la promoción es siempre a mano?
- ¿Nombre de la ficha del cliente solo «AgroYa», o con descriptor («AgroYa: fumigación con drones», 29 caracteres)?
- ¿Quién diseña el gráfico de funciones? ¿Se versionan las imágenes en `fastlane/metadata/.../images/`?
- ¿Capturas de tableta? (Recomendación: no para el lanzamiento.)
