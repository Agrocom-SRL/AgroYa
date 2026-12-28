# ADR 0062 — El cultivo y los obstáculos son de la solicitud, no de la propiedad

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-28 · **Decide:** el dueño · **Enmienda:** ADR 0014 (qué se pide en cada paso de publicar) y ADR 0023 (sugerencia de urgencia) · **Referencia:** ADR 0059 (la propiedad es un punto).

## Contexto

El registro de la propiedad pedía el cultivo y los obstáculos, que cambian de una campaña a otra. Publicar los copiaba y solo a veces los volvía a pedir, así que una solicitud podía salir con el cultivo vacío o con el terreno «limpio» sin que nadie lo hubiera elegido. Además, la ubicación se escribía a mano aunque el punto ya estuviera marcado, y la fecha deseada dependía de la zona horaria del teléfono.

## Decisión

1. **La propiedad** es ubicación en el mapa, nombre, hectáreas, departamento, provincia, municipio y «Cómo se llega» (opcional). No pide ni muestra cultivo ni obstáculos.
2. **La ubicación se sugiere por el punto.** Santa Cruz (`07`) viene por defecto. El municipio más cercano del índice empaquetado, sin red, rellena departamento, provincia y municipio. Los tres siguen al punto (ver la enmienda).
3. **La solicitud** pide siempre el cultivo y los obstáculos, los dos obligatorios. Una propiedad antigua que ya los tenía los usa como sugerencia inicial.
4. **La fecha deseada** viene en hoy y no admite días anteriores. «Hoy» es el día de Bolivia (UTC-4), igual que en el servidor (`DiaBolivia`).
5. **«Mis cultivos»** se arma desde las solicitudes del cliente, sin borradores ni canceladas, y es de solo lectura.
6. **La imagen de una propiedad** es su foto propia o la genérica; ya no depende del cultivo.

## Consecuencias

- El contrato no cambia. `POST` y `PUT /api/terrenos` dejan de enviar `cultivo` y `limpieza`, y lo que tenía una propiedad antigua se conserva en el servidor.
- El centro más cercano puede ser el del municipio vecino cerca de un límite: por eso los tres campos son editables.
- Quince municipios del índice no traen provincia: se sugiere el departamento y el municipio, y la persona elige la provincia.
- Como la fecha arranca en hoy, la sugerencia «¿Es urgente?» con su botón «Marcar como urgente» (ADR 0023) saldría siempre: se retira y queda solo el interruptor «Es urgente».

## Enmienda 2026-12-28: la zona sigue siempre al punto

El dueño probó la app y vio que, tras elegir algo a mano, mover el punto dejaba el departamento, la provincia y el municipio del lugar anterior y solo ofrecía un botón «Usar la ubicación del mapa». Se retira el botón y manda el punto:

- Al avanzar con un punto distinto, los tres campos se reemplazan por la zona del punto nuevo, también si se habían elegido a mano. Se resuelve al confirmar el punto, no en cada cuadro del mapa.
- Si el punto es el mismo (menos de 50 m del que dio la zona vigente), lo elegido a mano se respeta al ir y volver entre pasos.
- Un punto lejos de todo municipio, o un índice o catálogo que no cargó, deja los tres vacíos: nunca queda la zona del punto anterior. Un aviso corto pide elegirla a mano, y al avanzar otra vez desde el mapa se reintenta la lectura que falló.
- Santa Cruz por defecto vale solo mientras no hay un punto marcado.
- Abrir una propiedad para editarla no cambia la zona guardada; mover su punto sí.
