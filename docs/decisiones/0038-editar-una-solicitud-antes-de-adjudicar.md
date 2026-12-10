# ADR 0038 — Editar una solicitud antes de adjudicar

**Estado:** Aceptada, revisable · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Referencia:** ADR 0065 de `agroya-web` (AgroYa-web #500) · **Relacionada con:** ADR 0037

## Contexto

El cliente solo podía cambiar el precio de una solicitud publicada. La API ofrece `PATCH /api/solicitudes/{id}` (parcial) hasta antes de adjudicar y declara en `acciones` qué se puede editar (`puede_editar`, `campos_editables`). Un cambio de fondo cierra las ofertas vigentes y avisa a sus operadores; uno menor las deja.

## Decisión

1. **El servidor decide.** «Editar solicitud» aparece en el detalle solo si `acciones.puede_editar`; cada campo del formulario aparece solo si su nombre del contrato está en `acciones.campos_editables`. La app no deduce el permiso del estado ni clasifica cambios «de fondo».
2. **Formulario propio**, con los datos precargados y todos los campos de la solicitud: propiedad, tipo de aplicación, número de aplicaciones, tipo de insumo, productos del catálogo, quién pone el producto, hectáreas, cultivo, producto indicado, fecha deseada, urgencia (con fecha límite y motivo), limpieza, observaciones, precio y su justificación. Reutiliza los selectores y textos del asistente de solicitar. Los campos que no están en `acciones.campos_editables` se muestran deshabilitados con su valor, no ocultos. Solo viaja lo que cambió.
3. **Aviso de ofertas.** El contrato no expone la lista de campos de fondo como dato; vive en un solo lugar de la app, `camposDeFondo` (`solicitudes_repositorio.dart`), copia de la descripción de `campos_editables` y del ADR 0065 de la API. Con la solicitud `con_ofertas`, antes de guardar se confirma: si el cambio toca un campo de fondo, «Las ofertas recibidas se anularán y avisaremos a los operadores para que vuelvan a ofertar»; si es menor, que las ofertas siguen vigentes. El servidor es quien cierra las ofertas. Tras la respuesta, si la solicitud tenía ofertas y vuelve a `abierta`, se informa «Las ofertas recibidas se anularán y avisaremos a los operadores».
4. **Un mensaje por error:** `409 estado_no_permite_edicion`, `404`, `403`, `422` (con el motivo del servidor) y la falta de conexión.
5. **Repositorio** `editar` con implementación de red (`PATCH`) y demo (como el servidor: hasta antes de adjudicar; hectáreas o cultivo cierran las ofertas).
6. **Todo se edita sin volver a registrar:** terreno, tipo de aplicación, tipo de insumo, productos del catálogo, número de aplicaciones, urgencia, aporta producto y limpieza se suman al formulario, con la misma regla de `campos_editables`. El demo no cambia la propiedad (no conoce las del cliente); la red sí.

## Consecuencias

- `ApiClient` suma `patch` y `ClienteHttp` suma `parchar`.
- Si el servidor cambia qué campos son de fondo, hay que actualizar `camposDeFondo` (solo afecta el texto de la confirmación; la regla real es del servidor). Qué se puede editar sigue diciéndolo `campos_editables`.
