# ADR 0053 — Acceso y registro solo con código por correo

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-17 · **Decide:** el dueño · **Contraparte:** ADR 0089 de `agroya-web` (rama `feature/acceso-solo-correo`) · **Reemplaza en parte:** ADR 0050 (el SMS de Firebase deja de usarse en el acceso y el registro) y ADR 0049 (la elección «Celular o Correo»).

## Contexto

El SMS de Firebase Phone Auth (ADR 0050) cuesta cerca de USD 0,22 por mensaje en Bolivia; WhatsApp ya se había descartado (ADR 0048). El código de un solo uso para registrarse e ingresar pasa a llegar solo por correo, que no tiene costo por mensaje. La API ya acepta `POST /api/verificacion-celular/iniciar` con `{correo, app}`, `/confirmar`, `POST /api/sesion/por-celular` y los registros `registro-por-celular` con `telefono`; el ADR 0089 de `agroya-web` vuelve `telefono` obligatorio en el registro y rechaza el canal SMS.

## Decisión

1. **Acceso (cliente y operador):** la persona escribe solo su correo y recibe el código. Desaparecen la elección «Celular / Correo», el campo del celular en el acceso y el autocompletado del SMS en ese flujo.
2. **Registro:** el correo es obligatorio y es el que se verifica con el código. El celular es obligatorio como dato de contacto, **sin verificar**: se valida la forma boliviana (8 dígitos con `+591`, u otro país con `+`) y viaja como `telefono` en el registro. El antiguo «otro contacto opcional» pasa a ser este celular obligatorio.
3. **Sin cambios de contrato en la app:** `VerificacionCodigoRed` ya distingue el correo por su forma y envía `{correo, app}`; los cubits de registro ya mandan el otro contacto como `telefono`. El cambio es de pantallas y textos.
4. **Fuera de este cambio:** perfil, «Recuperar tu cuenta», eliminación de cuenta y el retiro de `firebase_auth` y `verificador_sms_*` (los usa el perfil). Van en un segundo PR.

## Consecuencias

- Compatible con la API de hoy (`telefono` opcional) y con la del ADR 0089 (`telefono` obligatorio, sin SMS).
- Una cuenta antigua creada solo con celular no puede ingresar desde la app hasta tener un correo; lo resuelve soporte o el panel.
- El envío depende del SMTP del servidor; si el canal falla, la pantalla del código muestra «canal no disponible» sin culpar a la persona.
