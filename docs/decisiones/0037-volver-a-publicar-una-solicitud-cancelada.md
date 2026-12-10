# ADR 0037 — Volver a publicar una solicitud cancelada

**Estado:** Aceptada, revisable · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Referencia:** ADR 0064 de `agroya-web` (AgroYa-web #495)

## Contexto

Una solicitud cancelada no se reabre. La API ofrece `POST /api/solicitudes/{id}/republicar` (cuerpo opcional `{publicar: bool}`, por defecto `true`), que crea una solicitud nueva con los mismos datos y deja la cancelada como está.

## Decisión

1. **El servidor decide.** El botón «Volver a publicar» aparece solo si `acciones.puede_republicar` es verdadero, en el detalle de la solicitud del cliente y en la tarjeta del historial. La app no deduce el permiso del estado.
2. **Confirmación breve** que explica que se reutilizan los datos; luego la llamada y la navegación a la solicitud nueva (`201` copia creada, `200` ya republicada: misma copia).
3. **Un mensaje por error:** `409 estado_no_permite_republicar`, `404` ajena, `422` terreno inexistente o regla de publicación, `403 cuenta_no_aprobada` (la copia queda en borrador) y `403 cuenta_en_espera`, además de la falta de conexión.
4. **Indicadores:** «Republicada desde #id» (`republicada_de_id`) en la copia y «Ya la volviste a publicar como #id» (`republicada_en_id`) en la cancelada.
5. **Fuera de este paso:** editar la solicitud (`puede_editar`, `campos_editables`) va en otro PR; el modelo ya trae esos campos.
