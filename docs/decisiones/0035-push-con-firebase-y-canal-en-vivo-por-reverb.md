# ADR 0035 — Push con Firebase Cloud Messaging y canal en vivo por Reverb

**Estado:** Aceptada, revisable · **Serie:** ADR propios de `agrocom-field` · **Fecha:** 2026-12-09 · **Reemplaza en parte:** ADR 0026, punto 5 (el push remoto ya existe) · **Completa:** ADR 0020 (registro del token push) · La distribución a las tiendas, con sus credenciales y su configuración de producción, es del ADR 0034.

## Contexto

El ADR 0026 (punto 5) decía que no había push remoto: sin `firebase_messaging`, con un puerto nulo y los avisos leídos de `GET /api/notificaciones` al abrir la app y al volver a primer plano. Decía también que los identificadores de paquete no cambiaban todavía. Las dos cosas dejaron de ser ciertas: las dos apps reciben push de Firebase Cloud Messaging, tienen un canal en vivo por WebSocket contra Reverb (el servidor de broadcasting de `agroya-web`) y usan los identificadores `com.agrocom.agroya.cliente` y `com.agrocom.agroya.operador`. Este ADR describe lo que hace el código hoy.

## Decisión

1. **Tres fuentes de cambios, un solo bus.** `BusDeCambios` (`lib/nucleo/notificaciones/domain/bus_de_cambios.dart`) recibe cambios de cuatro orígenes (`FuenteDeCambio.consulta`, `primerPlano`, `socket` y `push`) y los reparte a las pantallas abiertas por id de solicitud. Un cambio no trae datos: quien lo recibe vuelve a leer por la API, que decide (el servidor manda). Las pantallas no consultan por su cuenta: se refrescan por el bus.
2. **Consulta periódica como base.** `RevisorEnPrimerPlano` (`lib/nucleo/notificaciones/presentation/revisor_en_primer_plano.dart`) revisa los avisos cada 30 s con la app al frente, y cada 120 s mientras el socket está conectado; nunca se apaga. Sin push y sin socket la app sigue funcionando con esa consulta.
3. **Canal en vivo por Reverb (protocolo Pusher).** `CanalEnVivoPusher` (`lib/nucleo/envivo/data/canal_en_vivo_pusher.dart`, sobre `web_socket_channel`) y `PuenteSocket` (`lib/nucleo/envivo/domain/puente_socket.dart`):
   - Al entrar con sesión se suscribe a `private-usuario.{id}` (el id sale de `GET /api/auth/sesion`); cada canal privado se firma con `POST /api/broadcasting/auth` y el token de la persona (cabecera Bearer), que nunca va en la URL ni en logs.
   - `solicitud.cambio` se publica en el bus; `avisos.retirados` pone al día la bandeja y las alertas en cola; `mensaje.nuevo` llega por `private-conversacion.{solicitud}.{proveedor}` y lo agrega el chat abierto. `private-solicitud.{id}` queda disponible para quien lo necesite.
   - Reconecta solo con espera creciente (1, 2, 4… hasta 60 s) y, al volver tras una caída, pide releer todo, porque los eventos perdidos no se reponen. Un `401` o `403` al firmar no se reintenta.
   - La configuración entra por `--dart-define` (ADR 0004) en `ConfigReverb` (`lib/nucleo/entorno/config_reverb.dart`): `REVERB_APP_KEY`, `REVERB_HOST`, `REVERB_PORT` (443 por defecto) y `REVERB_SCHEME` (`wss`; `ws` solo con `localhost`, `127.0.0.1` o `10.0.2.2`). Sin clave o sin host el canal queda apagado y nada falla. La cabecera `Origin` es el dominio de `API_BASE_URL`, porque Reverb rechaza al cliente nativo que no la manda.
4. **Push con Firebase Cloud Messaging.** `firebase_core` y `firebase_messaging` (`lib/nucleo/notificaciones/push/`):
   - Firebase se inicia en Dart con las opciones de `ConfigFirebase` (`lib/nucleo/entorno/config_firebase.dart`), sin `google-services.json`, `GoogleService-Info.plist` ni plugin nativo. El archivo de entorno trae `FIREBASE_API_KEY`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID` y un appId por app (`FIREBASE_APP_ID_CLIENTE` y `FIREBASE_APP_ID_OPERADOR`); la raíz de composición de cada app elige el suyo. Si falta cualquiera de los cuatro valores no hay push (fuente nula) y los avisos se siguen viendo dentro de la app, igual que bajo `flutter test`.
   - `RegistroPush` registra el token de FCM con `POST /api/dispositivos` (`token` y `plataforma`: `android` o `ios`) al iniciar sesión y en cada renovación, y lo retira con `DELETE /api/dispositivos/{token}` al cerrar sesión, **antes** de borrar el token de sesión, porque la baja va autenticada. Un `404` al retirar se toma como hecho. El token vive solo en almacenamiento seguro (`TokenPushStoreSeguro`) y nunca va a un log ni a un mensaje de error. Se usa `getToken` (el token de registro de FCM que espera el contrato), no el identificador de instalación de `register()`.
   - `ManejadorDePush` (`lib/nucleo/notificaciones/domain/manejador_de_push.dart`): con la app abierta, el push se publica en el bus y el aviso del sistema lo presenta la app una sola vez (en iOS se apaga el banner propio de FCM en primer plano), sin sonar en el chat o la negociación que ya está en pantalla; si el mismo cambio ya llegó por el socket o la consulta dentro de la ventana de deduplicación, no se publica dos veces. El toque de un push, en segundo plano o lanzando la app, abre el mismo destino que el toque de un aviso local. El push lleva solo tipo, destino e id (`MensajePush`); el contenido se lee del servidor al abrir.
   - La app no registra un manejador en segundo plano (`onBackgroundMessage`): con la app cerrada, lo que se ve es la notificación que arma el sistema con lo que manda el servidor.
5. **Identificadores de paquete.** `applicationId` `com.agrocom.agroya` con sufijo por flavor (`.cliente`, `.operador`) en `android/app/build.gradle.kts`, y los mismos bundle id en `ios/Runner.xcodeproj`. Cada uno tiene su app registrada en el proyecto de Firebase, de ahí los dos appId.

## Alternativas descartadas

- **Solo push, sin socket.** FCM no garantiza entrega ni orden y no sirve para refrescar una negociación o un chat que la persona está mirando; el socket da eso con la app abierta y el push cubre la app en segundo plano o cerrada.
- **Solo socket, sin push.** Un socket no avisa con la app cerrada.
- **Archivos nativos de Firebase (`google-services.json`, `GoogleService-Info.plist`).** Obligarían a versionar o inyectar un archivo por flavor y por entorno; las opciones en `--dart-define-from-file` siguen el mismo camino que el resto de la configuración (ADR 0004) y quedan fuera de git.
- **Un cliente Pusher de terceros.** El protocolo que hace falta (suscribir canales privados firmados, ping y reconexión) cabe en `canal_en_vivo_pusher.dart` y `trama_pusher.dart` sobre `web_socket_channel`.

## Consecuencias

- El ADR 0026, punto 5, queda reemplazado por este en lo que toca al push y a los identificadores; sus otros puntos siguen vigentes. `UIBackgroundModes` con `remote-notification` ya tiene uso.
- `lib/nucleo/notificaciones/remotas/notificaciones_remotas.dart` (puerto nulo del ADR 0026) sigue en el código y su comentario dice que no hay proveedor; no es el camino del push. Retirarlo o alinearlo es una tarea aparte.
- Pruebas: `test/nucleo/notificaciones/push/registro_push_test.dart`, `test/nucleo/notificaciones/manejador_de_push_test.dart`, `test/nucleo/notificaciones/bus_de_cambios_test.dart`, `test/nucleo/notificaciones/revisor_con_socket_test.dart` y `test/nucleo/envivo/envivo_test.dart`.
- Los valores de Firebase y de Reverb de producción no entran al repo; cómo llegan al build de tienda lo decide el ADR 0034.
