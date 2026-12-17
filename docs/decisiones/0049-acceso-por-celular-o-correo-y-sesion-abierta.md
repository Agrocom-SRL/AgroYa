# ADR 0049 — Acceso por celular o correo y sesión abierta

**Estado:** Propuesta · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-16 · **Decide:** el dueño · **Contraparte:** ADR 0086 y 0087 de `agroya-web` (destino y canal del código, sesión que vence solo por inactividad; contrato en `docs/api/openapi.yaml`) · **Complementa:** ADR 0048 (código por SMS o correo, sin WhatsApp).

## Contexto

El ADR 0048 quitó WhatsApp y dejó al servidor la elección del canal. La API publicó el contrato (ADR 0086 de `agroya-web`): `POST /api/verificacion-celular/iniciar` recibe un `telefono` o un `correo` (uno solo) y un `canal` opcional (`sms` o `correo`) que corresponde al destino; `sesion/por-celular` y `registro-por-celular` aceptan el token de cualquiera de los dos; `UsuarioCampo.correo_verificado` es nuevo, y la sesión vence solo tras 90 días sin uso (cada petición la extiende). El SMS real llega con Firebase Phone Auth en un paso siguiente (ADR 0087 de `agroya-web`); hasta entonces, en producción, el SMS responde `503 canal_no_disponible`.

## Decisión

1. **La persona elige dónde recibe el código.** El paso de acceso de las dos apps (entrada y registro, `PasoCelularVista`) tiene un selector «Celular / Correo». Con «Celular» el campo es el de siempre y el código va por SMS; con «Correo» el campo es de correo y el código va al correo. La app solo revisa la forma; el servidor decide si el destino sirve y por qué canal sale. El destino viaja como `telefono` o como `correo` según su forma (`esCorreoDestino`).
2. **Pantalla del código.** El campo conserva `AutofillHints.oneTimeCode`: iOS sugiere el código del SMS o del Mail, y en Android lo sugiere el autocompletado de Google sin pedir permisos de SMS. Pegar el mensaje completo deja solo el código (primer grupo de 6 dígitos, también con espacio o guion). «Reenviar código» sigue con la espera que da el servidor. El autollenado de Firebase llega con el ADR de Firebase.
3. **Sesión abierta.** Una vez autenticada, la sesión queda en el almacenamiento seguro y al reabrir la app entra directo: la restauración no pasa por la pantalla de completar datos, que solo se ofrece tras un ingreso con código y nunca bloquea. Solo un `401` (token vencido por inactividad o revocado) borra el token y lleva al acceso, sin mensaje de error.
4. **Modo del envío.** La respuesta `202` de `iniciar` trae `modo`: `codigo` (correo, con `verificacion_id`) o `firebase` (SMS, sin `verificacion_id`). Mientras la app no integra Firebase, `modo: firebase` se trata como canal no disponible y la pantalla ofrece volver y elegir «Correo». *Enmendado por el ADR 0050:* la app envía el SMS con Firebase Phone Auth y canjea el ID token en la API.
5. **Textos sin el canal fijo.** «Ingresa con tu celular o correo», «Te enviamos un código de 6 dígitos a {destino}».

## Pendiente

- En el registro, anotar también el otro contacto (sin verificar) y ofrecer «Recibir el código por el otro medio» en la pantalla del código cuando la cuenta tiene ambos.
- ~~En el operador, abrir la app sin red con una sesión guardada muestra hoy el acceso~~: resuelto con el ADR 0050, muestra «Sin señal» con reintento.
- Recuperar la cuenta por correo o celular desde el Perfil y los textos legales y de soporte que lo describen.

## Alternativas descartadas

- **Un solo campo que detecta celular o correo.** Ahorra un toque, pero el teclado no puede ser numérico y de correo a la vez, y la persona no ve con claridad por dónde llegará el código.
- **Que la app elija el canal.** El servidor decide (invariante 2); la app solo dice qué destino eligió la persona.

## Consecuencias

- Los fixtures `test/fixtures/api_nucleo/verificacion-celular-*` reflejan el contrato vigente (destino por correo y `canal` en el `503`).
- Cuando llegue Firebase, el canal `sms` cambia de modo en el servidor; la elección «Celular / Correo» de la pantalla no cambia.
