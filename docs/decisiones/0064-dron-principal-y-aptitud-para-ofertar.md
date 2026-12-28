# ADR 0064 — El operador elige su dron principal y sabe por qué no puede ofertar

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-28 · **Decide:** el dueño · **Completa:** ADR 0063 (el Estado de cuenta dice qué falta) · **Contraparte:** ADR 0105 de `agroya-web` (el operador elige su dron principal)

## Contexto

Un operador con dos drones aprobados no podía decir con cuál trabaja. Además, el Estado de cuenta decía «No te falta nada» con un dron rechazado o sin fotos, y una cuenta aprobada sin equipo apto se enteraba al enviar la oferta, con un `422 equipo_no_apto`.

## Decisión

1. **El principal lo dice el servidor** (`principal` en cada dron; si no llega, es falso). «Mis drones» lo marca y, con más de un dron aprobado, ofrece «Usar como principal» en los otros aprobados (`PUT /api/proveedores/drones/{id}/principal`). Con uno solo no hay nada que elegir. El operador de una empresa ve la marca, sin la acción.
   La tarjeta lleva **una sola etiqueta**: «Principal» o, si el dron no está aprobado, su revisión con el motivo. El aprobado que no es el principal no lleva ninguna. No hay etiqueta de disponibilidad: el servidor no la informa y la app mostraba un «Disponible» fijo. El principal va primero en la lista.
2. **La app muestra lo que confirma el servidor y relee la lista**, también tras un rechazo. Cada `409` tiene su mensaje en la tarjeta del dron; sin señal no se afirma que el cambio no se hizo, porque repetirlo es seguro.
3. **Un dron nuevo en revisión no bloquea la cuenta** y la app lo dice: solo se revisa ese dron.
4. **El aviso `dron_principal_cambiado` abre «Mis drones»**, en la categoría `cuenta`. Un tipo que la app no conoce se sigue mostrando en la bandeja y no abre nada.
5. **El Estado de cuenta lee `requisitos`, `drones` y `aptitud` de `mis-datos`.** Los motivos de rechazo de los documentos salen de `requisitos`, sin leer la verificación. El motivo y las fotos de cada dron siguen llegando aparte (ADR 0063, punto 2). «No te falta nada» sale solo si no hay requisitos, drones rechazados, fotos por subir ni motivos de `aptitud`.
6. **Sin equipo apto se avisa antes de ofertar.** Con la cuenta aprobada y `aptitud.apto` falso, el mapa, las ofertas y el Estado de cuenta dicen por qué, y al tocar «Ofertar» sale la misma hoja que con la cuenta en revisión. Las fotos del dron nunca entran en esta cuenta.
7. **Un servidor sin estos campos** deja todo como en el ADR 0063: no se avisa de la aptitud y los rechazos se leen de `GET /api/verificacion`.

## Consecuencias

- `puede_ofertar` no alcanza para saber si se puede ofertar: hay que mirar también `aptitud`.
- Los códigos de `aptitud.motivos` que la app no conozca se muestran con un texto general que lleva a soporte.
