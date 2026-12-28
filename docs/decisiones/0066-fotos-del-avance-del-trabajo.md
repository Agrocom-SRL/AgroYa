# ADR 0066 — Fotos del avance del trabajo

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-28 · **Decide:** el dueño · **Enmienda:** ADR 0030 (punto 1: vuelven las fotos del avance, sin porcentaje ni etapas) · **Precisa:** ADR 0061 · **Contraparte:** ADR 0104 y ADR 0107 de `agroya-web`

## Contexto

Con el trabajo en marcha el cliente no tenía cómo ver qué pasaba en su lote. El dueño pidió que el operador pueda subir fotos de su progreso y que el cliente las vea.

## Decisión

1. **Una sección compartida, «Fotos del avance»** (`lib/nucleo/trabajo/avances`), debajo de «Lo acordado» en el trabajo de las dos apps. El operador sube y quita; el cliente solo mira, con fecha y comentario, y las abre a pantalla completa.
2. **El servidor decide.** Agregar depende de `puede_subir` y quitar de `puede_quitar`. Al llegar a `maximo` se dice, en lugar de ofrecer el botón.
3. **Vista previa antes de subir**, con comentario opcional. La foto se comprime en el teléfono (`PreparadorFoto`).
4. **Sin señal, la foto no se pierde ni se duplica.** Se queda en la vista previa con su comentario y «Reintentar» usa el mismo `uuid_cliente`. No se guarda en el teléfono ni se envía después sola (ADR 0010): salir sin subirla pide confirmación.
5. **Se actualiza sola** con el evento `avance_registrado` del trabajo. El aviso que recibe el cliente es de la categoría «Trabajo» y abre ese trabajo.
6. **La misma regla que en el chat:** junto al botón se recuerda evitar que se vean personas o viviendas.
7. **Terminado el trabajo**, las dos partes siguen viendo las fotos. Si no hubo ninguna, la sección no aparece.

## Consecuencias

- Las fotos son opcionales: no condicionan terminar el trabajo, calificar ni reclamar.
- Si el sistema cierra la app con la vista previa abierta, la foto se pierde.
- Las direcciones de las fotos vencen a los 15 minutos: la sección vuelve a pedirlas antes de abrir una.
