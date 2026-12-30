# ADR 0070 — Un trabajo a la vez y el dron de la oferta

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-29 · **Decide:** el dueño · **Contraparte:** `agroya-web`, que decide las reglas y publica los campos

## Contexto

Un operador puede tener varios drones y ofertas en varias solicitudes, pero solo puede hacer un trabajo a la vez. Al cliente no se le puede decir por qué un operador dejó de estar disponible: saber que tomó otro trabajo lo ofende.

## Decisión

1. **La regla la decide el servidor.** Con un trabajo en marcha, el detalle trae `puede_ofertar` y `GET /api/proveedores/mi` trae `trabajo_en_marcha` (`solicitud_id`, `inicio`, `puede_ofertar_hasta`). La app no calcula fechas. Con `puede_ofertar=false`, ofertar se reemplaza por un aviso con «Ver mi trabajo»; `409 operador_con_trabajo` dice lo mismo al ofertar, contraofertar y aceptar.
2. **Dron de la oferta.** La oferta nueva envía `dron_id`: el principal o el que el operador elija entre sus drones aprobados, que pasa a ser el principal. Contraofertar no cambia el dron.
3. **Ofertas retiradas solas** (`no_disponible`). El operador lee «Se retiró porque cerraste otro trato». El cliente lee solo «Este operador ya no está disponible», en la oferta, el aviso `operador_no_disponible` y el `409 otra_parte_no_disponible`.
4. **Textos separados.** Lo del cliente va en claves `cliente*` y lo del operador en claves `operador*`; ninguna pantalla del cliente usa las del operador.
5. **Campos ausentes:** la app se comporta como si no hubiera restricción.
