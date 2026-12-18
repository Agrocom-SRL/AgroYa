# AgroYa

AgroYa es un marketplace de fumigación con drones donde el precio se negocia. Este repositorio contiene las apps móviles; el motor del marketplace y la administración viven en el repositorio hermano `AgroYa-web`.

## Qué es AgroYa

Un cliente que necesita fumigar un cultivo publica una solicitud con un precio por hectárea. Los proveedores la ven en un mapa y aceptan el precio o contraofertan con su dron; el cliente elige, y al terminar cada parte califica a la otra. Los drones son los «vehículos».

Quiénes participan:

- **Cliente**: el dueño del campo o su encargado.
- **Proveedor**: operador propio de Agrocom, operador independiente o dueño de dron.
- **Administración y soporte**: aprueban cuentas, moderan y atienden reclamos desde la web de administración.

Qué hace la plataforma: conecta a las partes, registra el acuerdo del precio y el resultado, y gestiona cuentas, verificación de identidad, chat, calificaciones, rescisión y reclamos. Qué no hace: no cobra ni calcula comisión (el pago es directo entre las partes y la app solo muestra el monto acordado) y no registra lo que ocurre en el lote, que las partes acuerdan en persona. Las dos apps son en línea: toda acción de mercado necesita red, sin outbox ni registros del lote en el dispositivo (ADR 0030).

Agrocom SRL es la empresa titular del producto. «AgroYa» es el nombre visible de la app.

## Los dos repositorios

| Repositorio | Qué contiene |
|---|---|
| [`AgroYa`](https://github.com/Agrocom-SRL/AgroYa) (este) | Las apps móviles en Flutter: una sola base de código con dos flavors, `cliente` y `operador`. |
| [`AgroYa-web`](https://github.com/Agrocom-SRL/AgroYa-web) | La API REST en Laravel, que es el motor del marketplace (solicitudes, negociación, adjudicación, calificaciones, avisos), la web de administración y el contrato de API `docs/api/openapi.yaml`, que se genera allá. |

Las apps consumen ese contrato y nunca lo editan. El servidor decide las reglas (rondas, vigencias, cupo, montos, penalización); la app muestra lo que entrega y envía la respuesta.

## Las dos apps

Cada app admite un solo tipo de cuenta; el login lo declara y no hay selector de rol (ADR 0021 y 0024).

| Flavor | Nombre | Para quién |
|---|---|---|
| `cliente` | AgroYa | El dueño del campo o su encargado |
| `operador` | AgroYa Operador | El proveedor: operador de Agrocom, independiente o dueño de dron |

### Funciones de AgroYa (cliente)

- Registro, ingreso y recuperación de acceso, con el código de verificación en seis casillas; la cuenta opera en el mercado cuando un admin la aprueba.
- **Propiedades** con mapa de Google Maps y «Usar mi ubicación» para centrar el mapa (la posición no sale del dispositivo), cultivos y contactos de referencia.
- **Publicar una solicitud**: propiedad, hectáreas, tipo de aplicación, fecha, precio por hectárea y, si corresponde, urgencia.
- **Ofertas**: comparador de operadores con orden y filtros; aceptar, contraofertar o rechazar; perfil del operador y sus calificaciones.
- **Trabajo en marcha**: operador, contacto, dron, monto acordado y periodo tras la adjudicación; chat; **rescindir** con motivo; **«Trabajo terminado»**.
- **Calificar** al operador al cerrar el trabajo.
- **Reclamo** de un trabajo terminado: motivo y detalle, dentro del plazo que dice el servidor; ver su estado, la conversación y la decisión de soporte, escribir y retirarlo. No es un ticket de soporte.
- **Verificación de identidad** (Perfil · Mi cuenta, o desde el aviso de cuenta sin aprobar y el aviso de foto rechazada): selfie y cédula de identidad por el anverso y el reverso, siempre tomadas con la cámara (nunca de la galería); la tarjeta «Estado de la cuenta» muestra lo que falta; estado y siguiente paso tal como los informa el servidor, rechazo con motivo y «verificada por la oficina». Nada se guarda en el teléfono.
- Chat con reportar y bloquear, reportar un problema y, en Cuenta, datos personales, teléfono y eliminar la cuenta (con el código de seis casillas).
- **Ayuda y soporte** (Perfil, grupo «Ayuda»): canales de contacto copiables, página web de soporte y **tickets** (escribir a soporte con capturas, ver la conversación, responder, cerrar y reabrir); la respuesta llega a la campana y abre el ticket. No hay categoría «reclamo» en soporte: un reclamo se abre desde el trabajo; el aviso `reclamo_respondido` abre el reclamo y `reporte_revisado` se ve solo en la campana.
- **Versión mínima** (`nucleo/version/`): cada petición lleva `X-App`, `X-App-Plataforma` y `X-App-Version`; al arrancar y al volver a primer plano la app lee `GET /api/apps/version` y, bajo la mínima o con un `426`, muestra «Actualiza AgroYa» sin salida salvo «Actualizar»; bajo la recomendada, un aviso «Ahora no» una vez por arranque. Sin red no bloquea y la demo nunca bloquea.

### Funciones de AgroYa Operador

- Registro e ingreso, con el código de verificación en seis casillas; **verificación y documentos** (selfie y cédula de identidad por el anverso y el reverso, siempre con la cámara) y datos del dron.
- **Mapa de solicitudes abiertas** con filtros; detalle del lote y de la propiedad antes de ofertar, con las fotos del terreno en mosaico y, con más de una, «Ver las N fotos»: todas en cuadrícula de miniaturas y a pantalla completa con deslizamiento.
- **Ofertar y negociar**: aceptar el precio o contraofertar con su dron y la nota «¿Por qué este precio?»; «Mis ofertas» con su estado en la cola.
- **Mis drones**, disponibilidad («Disponible», «Ocupado» o «En trabajo») y avisos configurables (campana y lista dentro de la app).
- **Alarma de solicitudes nuevas y avisos en vivo**: con la app al frente llegan por el canal en vivo y se revisa cada 30 s, y con la app en segundo plano o cerrada, por push (ADR 0035); si el operador está «Disponible» y tiene los avisos activados, una solicitud nueva abre una alarma de pantalla completa con «Ver solicitud» y «Ahora no», vibración y el sonido del canal «Solicitudes nuevas». Las contraofertas, aceptaciones, rechazos y adjudicaciones del cliente salen como aviso en vivo y los mensajes como notificación. Tocar una notificación abre su pantalla (la solicitud, la negociación, el chat o el ticket de soporte) con la app abierta, en segundo plano o cerrada.
- **Preguntar por este precio**: en una oferta o contraoferta cuya negociación el servidor marca «En conversación», un botón secundario abre el chat de la solicitud con el precio por hectárea (y su nota «¿Por qué este precio?») escrito como borrador editable, en las dos apps. Sin esa señal del servidor no aparece; la app no replica cupos ni cola.
- **Servicios**: los trabajos adjudicados con el contacto del cliente y el chat; **rescindir** con motivo.
- **Calificar al cliente** al terminar o rescindir: estrellas, las etiquetas que entrega el servidor y comentario opcional, dentro del plazo del servidor; luego ve «Ya calificaste».
- **Reclamo** de un trabajo terminado (cobro pendiente, acceso negado o calificación abusiva): abrirlo, ver su estado y la respuesta, escribir y retirarlo.
- Calificaciones y actividad en el perfil, y eliminar la cuenta.
- **Ayuda y soporte** (Perfil, grupo «Ayuda»): los mismos tickets y canales de contacto que el cliente, sin categoría «reclamo» (el reclamo se abre desde el trabajo; `reclamo_respondido` lo abre y `reporte_revisado` se ve solo en la campana).

Pendiente por decidir, no vigente (`CLAUDE.md`): reserva automática del periodo, alarmas «hoy comienza tu labor» y exigir un mínimo de fotos.

## Cómo funciona

1. **Publicar.** El cliente elige su propiedad, fija las hectáreas y su precio por hectárea (Bs/ha).
2. **Ofertar.** El operador ve las solicitudes abiertas, revisa el lote y acepta el precio o contraoferta con el dron que usará.
3. **Negociar y elegir.** El cliente compara las ofertas y responde ronda por ronda; al aceptar una, la solicitud queda adjudicada.
4. **Trabajo en marcha.** Las partes ven el contacto, el monto acordado y el chat. Cualquiera puede rescindir con motivo, y quien rescinde recibe una penalización.
5. **Cerrar.** El cliente marca «Trabajo terminado»; el monto a pagar fuera de la app es hectáreas solicitadas por precio acordado, y cada parte califica a la otra.

El servidor decide las reglas (rondas, vigencias, cupo, montos, penalización); la app muestra lo que entrega y envía la respuesta.

## Para orientarte

- [`CLAUDE.md`](CLAUDE.md): reglas de marketplace, invariantes de datos, UI, seguridad y entrega.
- [`DESIGN.md`](DESIGN.md) y [`docs/diseno/`](docs/diseno/): guía de diseño, sistema visual, componentes, especificación de pantallas, tokens y capturas de referencia del handoff.
- [`docs/vision.md`](docs/vision.md): panorama completo del producto.
- [`docs/decisiones/`](docs/decisiones/): decisiones técnicas (ADR), p. ej. [0030](docs/decisiones/0030-la-app-conecta-y-acuerda-la-ejecucion-queda-entre-las-partes.md) (todo en línea), [0031](docs/decisiones/0031-controles-devsecops-en-la-ci-y-rutas-criticas.md) (controles de la CI) y [0032](docs/decisiones/0032-google-maps-como-motor-de-mapas.md) (Google Maps).
- [`docs/seguridad/`](docs/seguridad/): permisos, claves de Google Maps, firma de release y reglas de ramas.
- [`docs/gestion/`](docs/gestion/): cola de tareas, CI por impacto, informe de avance y brechas de la API.

## Arquitectura

```
lib/
  main_cliente.dart, main_operador.dart   puntos de entrada de cada flavor
  cliente/    solo la app AgroYa: app/, di/, demo/ y una carpeta por función (README.md)
  operador/   solo la app AgroYa Operador: app/, di/, demo/ y una carpeta por función (README.md)
  nucleo/     lo que usan las dos apps (marketplace, auth, api, ui, ubicación, notificaciones…)
  l10n/       textos visibles en español
```

BLoC feature-first en `presentation/`, `domain/` y `data/` (ADR 0009). `cliente/` y `operador/` no se importan entre sí: lo común vive en `nucleo/`. Cliente HTTP con `dio` (ADR 0001), dinero y hectáreas con el tipo decimal exacto de `decimal` y nunca `double` (ADR 0002), Material 3 con la identidad Industrial AgTech y mapas con Google Maps (`google_maps_flutter`, ADR 0032). Las pantallas se refrescan solas con el bus de cambios (`BusDeCambios`, en `nucleo/notificaciones/`), sin sondeo en cada pantalla.

## Requisitos

- Flutter 3.41+ / Dart 3.11+ (`flutter --version`)
- Android SDK con platform 29+ (Android 10 o superior)
- Un emulador o dispositivo Android, o el simulador de iOS para revisar la interfaz

## Configuración de entorno

La URL base de la API se pasa por build, nunca hardcodeada (ADR 0004). Copia el `.example` del entorno que necesites y ajusta `API_BASE_URL`; el archivo real no se commitea:

```
cp config/env.local.json.example config/env.local.json
```

Hay ejemplos para `local`, `staging` y `produccion`. En el simulador de iOS la API local se alcanza por `http://localhost:8000`; en el emulador de Android, por `http://10.0.2.2:8000`. El push (Firebase Messaging) se activa con `FIREBASE_API_KEY`, `FIREBASE_MESSAGING_SENDER_ID` y `FIREBASE_PROJECT_ID`, comunes a las dos apps, más `FIREBASE_APP_ID_CLIENTE` y `FIREBASE_APP_ID_OPERADOR` (cada app toma el suyo del mismo archivo); si a una app le falta alguno de sus valores no hay push y los avisos se ven dentro de la app. Las claves de Google Maps son secretos fuera del repositorio: ver [`docs/seguridad/claves-google-maps.md`](docs/seguridad/claves-google-maps.md).

### Canal en vivo (WebSocket)

Las dos apps abren, con sesión, un canal WebSocket contra Reverb (`private-usuario.{id}`): cada `solicitud.cambio` se publica en el `BusDeCambios` y las pantallas releen por la API; `avisos.retirados` (una solicitud dejó de estar disponible) hace que la campana relea la bandeja y que el operador descarte sus alertas en cola de esa solicitud. Se configura con `REVERB_APP_KEY`, `REVERB_HOST`, `REVERB_PORT` y `REVERB_SCHEME` (`ws` o `wss`). Sin `REVERB_APP_KEY` el canal queda apagado y la app sigue con su consulta de avisos de siempre. Con el socket conectado esa consulta se espacia de 30 s a 120 s (nunca se apaga) y vuelve a 30 s si el socket cae. Ejemplo para `config/env.local-ios.json` (el archivo vive fuera de git):

Con Firebase configurado, el push con la app abierta publica el mismo cambio en el bus (sin repetir lo que ya llegó por el socket ni mostrar un segundo banner) y, al tocarlo con la app en segundo plano o cerrada, abre el destino por estado de la solicitud (calificar, trabajo, negociación o chat), igual que el aviso local. Sin Firebase queda apagado.

```json
{
  "REVERB_APP_KEY": "<clave de la app Reverb>",
  "REVERB_HOST": "localhost",
  "REVERB_PORT": "8080",
  "REVERB_SCHEME": "ws"
}
```

## Correr cada flavor

```
flutter run --flavor cliente  -t lib/main_cliente.dart  --dart-define-from-file=config/env.local.json
flutter run --flavor operador -t lib/main_operador.dart --dart-define-from-file=config/env.local.json
```

Cambia `env.local.json` por `env.staging.json` o `env.produccion.json` según el entorno. En iOS el esquema de Xcode lleva el nombre del flavor: `flutter run --flavor cliente -d <simulador>`.

### Perfil demo (sin servidor)

Con `config/env.demo.json` cada flavor corre con datos ficticios y sin red (ADR 0010):

```
flutter run --flavor cliente  -t lib/main_cliente.dart  --dart-define-from-file=config/env.demo.json
flutter run --flavor operador -t lib/main_operador.dart --dart-define-from-file=config/env.demo.json
```

`SESION_DEMO` hace que la app arranque ya dentro; con `"SESION_DEMO": "false"` el cliente arranca como recién instalado.

## Verificación y entrega

```
flutter pub get
bin/verify          # solo lo afectado por el diff contra origin/develop
bin/verify --todo   # formato, análisis y suite completa
```

Los cambios entran por PR contra `develop` (skill `flujo-git-pr`). El detalle de qué corre la CI está en el skill `verificacion` y en [`docs/gestion/ci-por-impacto.md`](docs/gestion/ci-por-impacto.md).

## Créditos

Desarrollado por [Miguel Angel Escobar Lazcano](https://github.com/Angello-27) · [M.escobar_27@outlook.com](mailto:M.escobar_27@outlook.com)

Titular del producto: Agrocom SRL.
