# ADR 0050 — SMS del código con Firebase Phone Auth en la app

**Estado:** Reemplazada en parte por el ADR 0053 (acceso y registro solo por correo) · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-16 · **Decide:** el dueño · **Contraparte:** ADR 0087 de `agroya-web` y los PR #588 y #589 de `agroya-web` (`POST /api/verificacion-celular/firebase`; contrato en `docs/api/openapi.yaml`) · **Enmienda:** ADR 0049 (punto 4, «modo del envío»).

## Contexto

El ADR 0049 dejó el SMS como «canal no disponible» mientras la app no integrara Firebase: con un celular, `POST /api/verificacion-celular/iniciar` responde `202 {"modo":"firebase"}` sin `verificacion_id`. La API ya canjea el ID token de Firebase por el token de verificación de siempre (`POST /api/verificacion-celular/firebase`, `{firebase_id_token, app}` → `200 {token_de_verificacion, token_vence_en}`; `422 firebase_token_invalido`; `429` con `Retry-After`; `503 canal_no_disponible`). En local la API acepta tokens `prueba:+591…` con `FIREBASE_VERIFICADOR_FALSO=true`.

## Decisión

1. **Firebase solo verifica.** Con `modo: firebase`, la app llama `verifyPhoneNumber` (`firebase_auth`), muestra la misma pantalla del código, crea la credencial con los 6 dígitos, inicia sesión en Firebase, toma el ID token, **cierra la sesión de Firebase** y canjea el token en la API. Con ese token siguen `sesion/por-celular` y `registro-por-celular`, igual que con el correo. La sesión de AgroYa la abre siempre la API.
2. **Detrás de una interfaz.** `VerificadorSms` (dominio) tiene la implementación real (`VerificadorSmsFirebase`) y la falsa (`VerificadorSmsFalso`). `VerificacionCodigoRed` la recibe: la pantalla y el cubit no saben si el código lo mandó el servidor o Firebase. El id de Firebase viaja como `firebase:<id>`.
3. **Fallas.** `invalid-verification-code`/`session-expired` → código inválido bajo el campo; `too-many-requests`/`quota-exceeded` → espera; red → sin conexión; app sin autorizar, número inválido, reCAPTCHA fallido o Firebase sin configurar → «canal no disponible», que ofrece volver y elegir «Correo». `422 firebase_token_invalido` se reintenta (no es culpa del código escrito).
4. **Autollenado en Android.** Si Play Services lee el SMS (`verificationCompleted` con `smsCode`), el código llena la casilla y se confirma solo, sin permisos de lectura de SMS. iOS sigue con `AutofillHints.oneTimeCode`.
5. **Reenvío.** Firebase no informa vencimiento ni espera: la app no muestra «vence en» y ofrece otro SMS a los 30 s; el reenvío vuelve a pasar por `iniciar` (el servidor limita) y reutiliza el `forceResendingToken`.
6. **Modo de desarrollo.** `FIREBASE_AUTH_FALSO=true` en `config/env.local*.json` salta Firebase en simuladores: cualquier código de 6 dígitos canjea `prueba:<telefono E.164>` contra la API local. Se ignora en builds de release y contra cualquier API que no sea `http://` (staging y producción van por HTTPS); una prueba lo fija.
7. **Sin configuración, sin caída.** Sin las claves de Firebase en el entorno (simuladores iOS con `env.local-ios.json`) el SMS es «canal no disponible» y la pantalla ofrece el correo.

## Pendiente

- iOS en dispositivo: APNs (clave `.p8` subida a Firebase) y, para el reCAPTCHA de respaldo, el URL scheme con el app id codificado (`app-1-…-ios-…`) en `Info.plist` de cada flavor; no se agregó porque el repo no trae `GoogleService-Info.plist` ni app ids de iOS.
- Android: huellas SHA-1 y SHA-256 (debug, release y la de Play App Signing) de cada flavor en Firebase, y Play Integrity activado.
- Verificación instantánea de Android (`verificationCompleted` sin `smsCode`): hoy se espera el código.
- En el registro, anotar el otro contacto sin verificar: el `openapi.yaml` de `registro-por-celular` aún no documenta `telefono` ni `correo` (la validación sí los acepta); se pide a `agroya-web` antes de consumirlos.

## Alternativas descartadas

- **Enviar el SMS desde el servidor con un proveedor propio.** Más caro y más trámite que Firebase, que ya está en el proyecto para los push.
- **Mantener la sesión de Firebase.** Daría dos sesiones que reconciliar; Firebase solo prueba la posesión del número.
