# ADR 0061 — «Trabajo en marcha» desde la adjudicación y cierre por el operador

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-28 · **Decide:** el dueño · **Enmienda:** ADR 0030, punto 5 («Trabajo terminado» lo marca el cliente), ADR 0013 (línea de tiempo, detalle y pantalla del trabajo) y ADR 0009 (quién escribe «Trabajo terminado») · **Contraparte:** ADR 0102 de `agroya-web`, que mueve el cierre al proveedor adjudicado y cierra el chat al finalizar · **Precisa:** ADR 0060 (piezas compartidas en `nucleo`).

## Contexto

La app del cliente decía «Trabajo adjudicado» o «Trabajo en marcha» según la fecha acordada y la del operador decía siempre «Trabajo en marcha»: el mismo trabajo tenía dos nombres. El cliente marcaba el final de un trabajo que hace otro, y para ver al operador, escribirle o rescindir tenía que pasar del detalle de su solicitud a una segunda pantalla. El operador no veía destacado lo que el cliente escribió ni los obstáculos que declaró: la app leía `acceso_dificil`, un dato que ninguna app envía.

## Decisión

1. **Un solo nombre.** `adjudicada` y `en_ejecucion` son «Trabajo en marcha» en las dos apps, sin mirar la fecha. Los nombres viven en `EtapaTrabajo` (`lib/nucleo/trabajo/domain/etapa_trabajo.dart`). La línea de tiempo del cliente es: publicada, ofertas, «Trabajo en marcha», «Trabajo terminado» y calificación. No hay botón «Iniciar».
2. **El operador cierra.** «Trabajo terminado» está solo en la app `operador`, como acción principal del trabajo, con una confirmación que dice que se cierra el chat y se abre la calificación. «Pasar a En trabajo» queda como secundaria. La app `cliente` no llama a `POST /api/solicitudes/{id}/finalizar`.
3. **Si el operador no cierra.** El cliente ve que lo marca el operador y usa «Reportar un problema», que con el trabajo en marcha abre un ticket de soporte ligado a la solicitud: el servidor admite un reclamo solo con el trabajo terminado. El equipo lo cierra desde el panel (ADR 0102 de `agroya-web`, punto 8). Al eliminar la cuenta con un trabajo en marcha, la app ofrece solo rescindir.
4. **Una sola pantalla del cliente.** El detalle de la solicitud es también el del trabajo: operador, teléfono y «Llamar», dron, monto y periodo, calificar, reclamo y, al final, rescindir. `SeguimientoPantalla` se elimina y todos los accesos llevan al detalle. «Mensajes» va junto a «Abrir en Google Maps», solo con operador adjudicado, y se apila si no cabe.
5. **Calificar se ofrece sola** cuando el trabajo termina con el detalle abierto o cuando se llega desde un aviso; desde una lista se ve el detalle con su botón.
6. **El chat terminado es un historial.** Se lee y no se escribe (`solo_lectura`). «Reclamar a soporte» envía la conversación como prueba con el reporte que ya existe (`POST /api/solicitudes/{id}/chat/reportar`), que el servidor admite para las dos partes aunque el chat esté cerrado.
7. **Lo que el operador debe saber.** Las observaciones del cliente se destacan en la solicitud abierta, en la negociación y en el trabajo, con los obstáculos (`limpieza`) y la disposición de los lotes. `acceso_dificil` deja de leerse. El cultivo de la solicitud manda sobre el del terreno.

## Consecuencias

- El cliente no controla el momento del cierre: si el operador cierra algo que no terminó, abre un reclamo en el plazo del servidor.
- Las fotos de avance del operador van en otro PR. Su lugar es, en las dos apps, debajo de lo acordado.
- Los términos publicados todavía dicen que lo marca el cliente; cambiarlos es una decisión aparte del dueño (ADR 0102 de `agroya-web`).

## Alternativas descartadas

- **Mantener las dos pantallas del cliente.** Repiten datos y esconden el chat detrás de un botón.
- **Un reclamo con el trabajo en marcha.** El servidor lo rechaza; el ticket llega al mismo equipo.
