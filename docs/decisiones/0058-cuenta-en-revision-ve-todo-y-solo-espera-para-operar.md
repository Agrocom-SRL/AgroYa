# ADR 0058 — La cuenta en revisión ve todo y solo espera para operar

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-17 · **Decide:** el dueño · **Enmienda:** ADR 0024, punto 4 (el proveedor no aprobado ya no ve un contador en lugar del mapa) · **Referencia:** ADR 0094 de `agroya-web` (el servidor deja ver el mercado a la cuenta en revisión y agrega `ve_solicitudes` y `puede_ofertar`).

> **Nota:** El punto 1 lo enmienda el ADR 0063 (2026-12-28): la falta de fotos del dron ya no retiene en el Estado de cuenta.

## Contexto

Los pendientes del Estado de cuenta son lo que la persona hace (subir documentos, registrar el dron y sus fotos), no lo que aprueba el administrador. Al terminarlos, la persona quedaba frente al Estado de cuenta hasta la aprobación, sin ver el mapa. El dueño decidió que la cuenta no aprobada puede ver todo y que solo espera la aprobación para operar.

## Decisión

1. **Al terminar sus pendientes, la app lleva a su inicio** aunque la cuenta siga en revisión. En `operador`, la pestaña Mapa muestra el mapa cuando el servidor dice `siguiente_paso: en_revision` (o la cuenta está aprobada); mientras falte algo (documentos, dron, fotos) sigue el Estado de cuenta con «Qué falta».
2. **Rechazada o suspendida, sigue el Estado de cuenta**: la rechazada tiene algo por corregir y el botón «Volver a enviar a revisión»; la suspendida no ve el mapa (el servidor responde `403 proveedor_no_habilitado`).
3. **La cuenta en revisión ve el mapa, las solicitudes y sus detalles**, con los mismos datos que la aprobada antes de ofertar (sin datos de contacto del cliente). La app usa `permisos.ve_solicitudes` de `mis-datos`; sin ese campo (servidor anterior) vale `recibe_solicitudes`.
4. **Ofertar espera la aprobación.** Al tocar «Ofertar» o aceptar el precio, si el servidor dice `puede_ofertar: false`, una hoja explica «Tu cuenta está en revisión» y ofrece «Ver estado de cuenta». Si el servidor responde `403 cuenta_no_aprobada` igual se muestra el mismo texto. La app no replica la regla.
5. **El aviso de permisos de las alertas (ADR 0036)** solo se muestra sobre el mapa de la cuenta aprobada, que es la que recibe solicitudes nuevas.
6. El cliente ya entraba a su inicio sin aprobación: ve todo y el botón para publicar queda deshabilitado con el aviso «Tu cuenta está en revisión» y el camino a la verificación (sin cambios en este ADR).
