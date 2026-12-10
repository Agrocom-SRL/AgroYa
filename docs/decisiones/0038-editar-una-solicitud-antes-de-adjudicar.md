# ADR 0038 — Editar una solicitud antes de adjudicar

**Estado:** Aceptada, revisable · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Referencia:** ADR 0065 de `agroya-web` (AgroYa-web #500) · **Relacionada con:** ADR 0037

## Contexto

El cliente solo podía cambiar el precio de una solicitud publicada. La API ofrece `PATCH /api/solicitudes/{id}` (parcial) hasta antes de adjudicar y declara en `acciones` qué se puede editar (`puede_editar`, `campos_editables`). Un cambio de fondo cierra las ofertas vigentes y avisa a sus operadores; uno menor las deja.

## Decisión

1. **El servidor decide.** «Editar solicitud» aparece en el detalle solo si `acciones.puede_editar`; cada campo del formulario aparece solo si su nombre del contrato está en `acciones.campos_editables`. La app no deduce el permiso del estado ni clasifica cambios «de fondo».
2. **Formulario propio y compacto**, con los datos precargados y solo los campos editables (hectáreas, cultivo, producto, fechas, observaciones, precio y su justificación). Solo viaja lo que cambió.
3. **Aviso de ofertas.** Con la solicitud `con_ofertas`, antes de guardar se avisa que, si el cambio es de fondo, las ofertas se anularán y se avisará a los operadores; el contrato no dice de antemano si un cambio lo será. Tras la respuesta, si la solicitud tenía ofertas y vuelve a `abierta`, se informa «Las ofertas recibidas se anularán y avisaremos a los operadores».
4. **Un mensaje por error:** `409 estado_no_permite_edicion`, `404`, `403`, `422` (con el motivo del servidor) y la falta de conexión.
5. **Repositorio** `editar` con implementación de red (`PATCH`) y demo (como el servidor: hasta antes de adjudicar; hectáreas o cultivo cierran las ofertas).
6. **Fuera de este paso:** terreno, tipo de aplicación, tipo de insumo, productos del catálogo, número de aplicaciones, urgencia y limpieza; se agregan al formulario cuando se necesiten, con la misma regla de `campos_editables`.

## Consecuencias

- `ApiClient` suma `patch` y `ClienteHttp` suma `parchar`.
- Si el servidor cambia qué campos son de fondo, la app no cambia: lo dice `campos_editables` y el ADR 0065.
