# ADR 0051 — Datos personales: edición única y solicitudes de cambio en la app

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-17 · **Decide:** el dueño · **Contraparte:** [ADR 0088 de `agroya-web`](https://github.com/Agrocom-SRL/AgroYa-web/blob/develop/docs/decisiones/0088-datos-personales-con-edicion-unica-y-solicitudes-de-cambio.md) y el PR Agrocom-SRL/AgroYa-web#593 (`GET`/`PUT /api/cuenta/datos`, `POST /api/cuenta/datos/solicitudes`).

## Contexto

«Mis datos» mostraba un candado («Editar el perfil todavía no está disponible») porque la API no tenía la edición de datos personales. La app había propuesto el contrato en `docs/gestion/solicitud-api-datos-personales.md`; `agroya-web` lo publicó con otra forma (ADR 0088).

## Decisión

1. **El contrato manda.** La app adopta la forma del ADR 0088: `nombres` y `apellidos` separados, `documento_identidad {tipo: ci | pasaporte | licencia_conducir, numero}`, solicitudes con `motivo` y los `datos` propuestos (solo los que cambian), estados `pendiente | aprobada | rechazada` con `motivo_rechazo`.
2. **El servidor decide.** La pantalla compartida `DatosPersonalesPantalla` (en `nucleo`, la misma para cliente y operador) muestra el formulario solo si `puede_editar`, el botón «Solicitar un cambio» solo si `puede_solicitar` y el estado de `solicitud` tal como llega (pendiente con lo propuesto, rechazada con su motivo, aprobada). La app no replica reglas de estado.
3. **Edición única con aviso y confirmación.** Un aviso dice que es la única vez y un diálogo confirma antes del `PUT`. Un `409 edicion_agotada` relee el estado; un `422` (`documento_en_uso` o validación) muestra el mensaje del servidor.
4. **La solicitud elige los campos.** La persona marca qué datos cambia (nombres, apellidos, documento), escribe los nuevos y el motivo (10 a 1000 caracteres). `409 solicitud_abierta` y `422 sin_cambios` tienen su texto.
5. **Correo y celular solo se leen.** Se cambian verificándolos en «Recuperar tu cuenta» (ADR 0087, paso 4, de `agroya-web`); la pantalla los muestra con su estado de verificación y un acceso a esa pantalla.
6. **La cuenta en revisión no bloquea** nada de esto (punto 5 del ADR 0088).
7. `DatosPersonalesRed` habla con `MarketplaceHttp` y queda disponible; la solicitud escrita de la app se borra porque el contrato ya existe.

## Consecuencias

- «Mis datos» pierde el candado: «Editar perfil» abre los datos personales en las dos apps.
- La empresa (razón social, documento fiscal) queda fuera hasta que el ADR 0088 lo decida.
- Avisar por push cuando se resuelve una solicitud queda pendiente en la API.
