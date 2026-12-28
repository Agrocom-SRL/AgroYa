# ADR 0030 — La app conecta y acuerda; la ejecución queda entre las partes

**Estado:** Aceptada, revisable; punto 5 enmendado por el [ADR 0061](0061-trabajo-en-marcha-y-cierre-por-el-operador.md) y punto 1 por el [ADR 0066](0066-fotos-del-avance-del-trabajo.md) (vuelven las fotos del avance) · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-01 · **Decide:** el dueño · Contrato: ADR 0052 de `agroya-web` (`docs/decisiones/0052-alcance-reducido-rescision-con-penalizacion-y-cierre-por-el-cliente.md`).

## Contexto

La app conecta al cliente que quiere un servicio con el operador que lo ofrece, registra el acuerdo previo del precio (sin pagos) y registra el resultado. Lo que ocurre en el lote lo acuerdan las partes en persona. Agrocom no es responsable del avance ni de la ejecución: acompañarlos dentro de la app agrega trabajo al operador y no cambia lo que Agrocom registra, que es quién acordó qué, a qué precio y cómo terminó.

## Decisión

1. **Alcance de la app.** Publicar, negociar, adjudicar, ver el contrato, conversar, rescindir, marcar el trabajo terminado y calificar. La app no registra inicio, avance, fotos de avance, cierre con hectáreas ni ubicación del operador, y no calcula un precio final por hectáreas ejecutadas.
2. **Negociación.** Como en el ADR 0016, con una nota opcional «¿Por qué este precio?» (`justificacion_precio`) en la oferta, la contraoferta y el cambio de precio.
3. **Contrato en ejecución.** Tras adjudicar, el cliente ve «Trabajo en marcha»: operador, contacto, dron, precio por hectárea, monto acordado (hectáreas solicitadas × precio, `Decimal`), periodo y chat. El operador ve sus contratos en línea (`GET /api/proveedores/mi/servicios`) con el contacto del cliente y el chat, y marca a mano su disponibilidad «En trabajo» para no recibir avisos.
4. **Rescindir.** Cualquiera de las dos partes, con la solicitud en `adjudicada` o `en_ejecucion`, con motivo obligatorio de 10 a 500 caracteres (`POST /api/solicitudes/{id}/rescindir`). A quien rescinde se le registra una penalización que cuenta como una calificación de 1 estrella en su promedio; es un registro propio, no una calificación de la contraparte. Después de adjudicar, `cancelar` y `cancelar-proveedor` responden `usar_rescindir`: la app solo ofrece rescindir. La app muestra el aviso previo y el resultado que entrega el servidor y no replica reglas.
5. **Trabajo terminado.** Lo marca solo el operador (ADR 0061; `POST /api/solicitudes/{id}/finalizar`) y la solicitud pasa a `finalizada`; el monto final es el monto acordado, que calcula el servidor y se paga fuera de la app.
6. **Calificación mutua.** Tras terminar o rescindir, cada parte califica a la otra durante 7 días, cada una en su propio registro.
7. **Las dos apps son en línea.** El flavor `operador` no es offline-first: no hay registros del lote, ni base local de datos de campo, ni outbox, ni motor de sincronización. Toda acción se confirma con el servidor; sin red, la pantalla lo dice y ofrece reintentar, y no se encola nada. El chat sigue.
8. **Privacidad.** La app no envía ni recibe la ubicación del operador. No hay botón de auxilio (SOS) ni incidencias del lote.

## Pendiente por decidir (no vigente)

- Reserva automática del periodo con una fecha fin referencial del cliente, operador «Ocupado» en ese periodo y alarmas «hoy comienza tu labor».
- Mínimo de 3 fotos del dron y de la propiedad, y «exigir fotos».

## Alternativas descartadas

- **Mantener el seguimiento opcional.** Deja a Agrocom como garante de algo que las partes acuerdan en persona.
- **Cancelar sin penalización tras adjudicar.** Crea un camino sin costo para romper un acuerdo; la única salida es rescindir.

## Consecuencias

- Se elimina el ADR 0017 (seguimiento del servicio) y se reescriben las secciones de ejecución, ubicación y sincronización de los ADR 0009, 0012, 0013, 0016, 0018, 0020, 0025 y 0026.
- Las invariantes físicas del flavor `operador` (lectura desde `drift`, `uuid_cliente`, outbox, orden por `secuencia`, evidencias en cola, replay) dejan de aplicar; queda la regla de dinero y hectáreas con `Decimal` (ADR 0002).
- `nucleo/sync`, `nucleo/db` y la ejecución del operador ya se retiraron. `nucleo/ubicacion` y `nucleo/evidencias` siguen existiendo con otro uso: el primero es el catálogo de departamentos y provincias y el buscador de lugares del mapa; el segundo, la compresión de las fotos antes de subirlas. Ninguno guarda datos del lote en el dispositivo.
