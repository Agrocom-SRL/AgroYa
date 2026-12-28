# ADR 0042 — Re-aceptación de los documentos legales en la app

**Estado:** Aceptada, enmendada por el [ADR 0065](0065-aceptacion-unica-en-el-primer-ingreso.md) (se acepta una sola vez; la pantalla dice «Antes de empezar») · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Decide:** el dueño · **Contraparte:** ADR 0077 de `agroya-web` (PR https://github.com/Agrocom-SRL/AgroYa-web/pull/514; contrato en `docs/api/openapi.yaml`: `legal_pendiente` en la sesión y `POST /api/cuenta/aceptaciones`) · **Se apoya en:** el invariante «el servidor decide»

## Contexto

Cuando cambia la versión vigente de los términos o de la privacidad, la cuenta con sesión debe aceptarlos de nuevo. La API lo dice con `legal_pendiente` (`null` si está al día; si no, solo los documentos pendientes con `version` y `url`) y recibe la aceptación en `POST /api/cuenta/aceptaciones`.

## Decisión

1. **Una compuerta común** (`CompuertaLegal`, `lib/nucleo/legal/`) envuelve lo que ve una persona con sesión en los dos flavors. Mientras el servidor diga que hay algo pendiente, muestra «Actualizamos los términos» en lugar de la app; no se puede salir con «atrás».
2. **La app no compara versiones.** Pregunta `legal_pendiente` a `GET /api/auth/sesion` al entrar (sesión nueva, restaurada o renovada) y al volver a primer plano, y muestra solo lo que llega. Lee el campo con `MapeoLegal.pendiente`, el mismo mapeo para `auth/token` y `auth/renovar`.
3. **Aceptar** envía `terminos_version` y `privacidad_version`. Si solo uno está pendiente, la versión del otro es la vigente de `GET /api/legal/vigentes`.
4. **`422 version_legal_desactualizada`:** los textos cambiaron mientras la persona leía; la app vuelve a pedir lo pendiente, muestra los nuevos con un aviso y pide aceptar de nuevo. **`403 cuenta_en_eliminacion`:** la compuerta deja pasar; ese flujo es otro.
5. **Si no se puede verificar** (sin red o error), la persona pasa: la sesión acaba de resolverse y el servidor vuelve a decir lo pendiente en la siguiente verificación. Errores al aceptar quedan en pantalla con el botón para reintentar y «Cerrar sesión» como salida.
6. **Sin tocar DI ni las sesiones.** `LegalRed` y `LegalDemo` implementan `ReaceptacionLegalRepositorio`; la compuerta lo toma del `LegalRepositorio` que ya está en el árbol. Se registra con una línea en la puerta de cada flavor (`PuertaAccesoCliente`, `PuertaAcceso`). La demo siempre está al día.
7. **Textos** solo en `app_es.arb` (`reaceptacion*`).

## Consecuencias

- Una petición extra a `GET /api/auth/sesion` al entrar; a cambio no se acopla a las sesiones de cada flavor ni a la renovación.
- Los enlaces reutilizan `mostrarDocumentoLegal` del registro.
