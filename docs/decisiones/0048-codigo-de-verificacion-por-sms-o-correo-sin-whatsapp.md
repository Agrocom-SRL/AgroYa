# ADR 0048 — Código de verificación por SMS o correo, sin WhatsApp

**Estado:** Propuesta · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-16 · **Decide:** el dueño · **Contraparte:** ADR 0086 de `agroya-web` (el canal del código lo decide el servidor; el contrato llega en `docs/api/openapi.yaml`) · **Reemplaza:** en lo que toca a WhatsApp, los ADR 0039, 0044 y 0045 (y el canal del código y el autocompletado que describe el ADR 0047) · **Mantiene:** el registro y el acceso sin usuario ni contraseña con el celular verificado (ADR 0045 y 0047).

## Contexto

El ADR 0045 hizo que el servidor enviara el código de 6 dígitos por WhatsApp con una plantilla de autenticación de Meta, y que la app lo recuperara sola en Android (autocompletado con `com.whatsapp.otp.OTP_RETRIEVED`) o pegándolo en iOS. Para usar esa plantilla Meta exige verificar el negocio, y el 2026-12-16 el dueño decidió abandonar WhatsApp: nada de Meta ni de WhatsApp queda en el producto. El ingreso seguirá siendo con un código, enviado por SMS al celular o por correo, según decida el servidor (ADR 0086 de `agroya-web`).

## Decisión

1. **Se quita WhatsApp de la app.** Se borran el canal nativo de Android (`WhatsappCodigoCanal.kt`, su receptor y su actividad de `OTP_RETRIEVED`, las `queries` de `com.whatsapp` del manifiesto y su registro en `MainActivity`), el canal de Dart `AutocompletadoCodigo` con su inyección en los dos flavors, el canal `whatsapp` de `CanalCodigo` (el teléfono se verifica por SMS) y el WhatsApp de los canales de soporte. El código se escribe siempre a mano en el campo, que ya existía como respaldo; el teclado del sistema puede ofrecerlo.
2. **Textos sin el canal.** Los textos visibles no nombran el canal: «Te enviaremos un código», «Te enviamos un código de 6 dígitos al…». Así sirven igual para SMS o correo.
3. **El servidor decide el canal.** El ingreso será por celular (SMS) o por correo según lo que defina el contrato del ADR 0086 de `agroya-web`. Este ADR no cambia el contrato ni el flujo de pantallas: eso llega en otro cambio, cuando la API lo publique.
4. **Proveedor de SMS pendiente.** El dueño elige entre Firebase Phone Auth (el envío y la verificación los hace Firebase desde la app) o un proveedor de SMS del servidor. Hasta esa elección la app no incorpora ningún SDK de SMS.

## Alternativas descartadas

- **Mantener WhatsApp con la plantilla de autenticación.** Exige verificar el negocio ante Meta, un trámite que el dueño no va a hacer.
- **Dejar el autocompletado nativo apagado pero en el código.** Sería código muerto que nombra un servicio que el producto no usa y que pide permisos de visibilidad de paquetes (`queries`) sin motivo.

## Consecuencias

- Hasta que la API defina el nuevo canal, el flujo de pantallas es el mismo y el código se escribe a mano.
- Si el dueño elige Firebase Phone Auth, el cambio de la app agrega la dependencia con su motivo escrito en el PR (política de dependencias) y su ADR; si elige un proveedor del servidor, la app no cambia más allá de los textos.
- Los fixtures del contrato (`test/fixtures/api_*`) reflejan la API vigente y se actualizan cuando `agroya-web` regenere `docs/api/openapi.yaml`.
