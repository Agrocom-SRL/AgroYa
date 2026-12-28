# ADR 0065 — Aceptación única de los documentos legales en el primer ingreso

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-28 · **Decide:** el dueño · **Enmienda:** [ADR 0042](0042-reaceptacion-de-los-documentos-legales-en-la-app.md) · **Contraparte:** ADR 0108 de `agroya-web`

## Contexto

Las cuentas que crea la oficina entraban a la app sin aceptar los términos, y Google exige aceptarlos antes de crear contenido. La pantalla del ADR 0042 sigue conectada en las dos apps, pero su texto hablaba de documentos que cambiaron, y ya no se vuelve a pedir la aceptación cuando cambian.

## Decisión

1. **Se acepta una sola vez.** Quien se registra en la app, en la casilla del registro. La cuenta que creó otra persona, en su primer ingreso. El servidor decide a quién le falta con `legal_pendiente`; la app no guarda ni compara nada.
2. **La misma compuerta y la misma pantalla,** con otro texto: «Antes de empezar» y «Lee y acepta los términos y la política de privacidad para usar AgroYa. Te lo pedimos una sola vez.». No se cierra con «atrás»; la salida es «Cerrar sesión».
3. **El aviso «Los textos cambiaron mientras los leías» se queda:** solo aparece si se publica una versión con la pantalla abierta (`422 version_legal_desactualizada`).

## Consecuencias

- Si la app no puede verificar, deja pasar (ADR 0042, punto 5). El servidor responde `403 aceptacion_pendiente` al publicar, ofertar, escribir o subir fotos, y la pantalla sale en la siguiente verificación.
- La 1.0.2 muestra la misma pantalla con el texto anterior.
