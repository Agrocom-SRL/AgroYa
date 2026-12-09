---
name: marketplace-politicas
description: Resumen operativo de las políticas del marketplace de fumigación con drones de Agrocom — roles, ciclo de una solicitud, negociación de ofertas por precio por hectárea, qué ve cada parte, calificaciones, rescisión con penalización, trabajo terminado, monto acordado sin cobro en la app, aprobaciones y reglas de red. Usar antes de diseñar o implementar cualquier pantalla, caso de uso o regla que dependa de quién puede hacer qué y cuándo.
---

# Políticas del marketplace — referencia operativa

Agrocom es un marketplace de servicio de fumigación con drones donde el precio se negocia. El cliente publica una solicitud con un precio por hectárea; los operadores la ven en un mapa y aceptan o contraofertan; el cliente elige. Los drones son los "vehículos". Agrocom es el nexo y el registro del acuerdo y del resultado, y además un proveedor propio que compite como cualquier otro. Agrocom no es responsable del avance ni de la ejecución: lo operativo en el lote lo acuerdan en persona las partes (ADR 0030). Cada regla de abajo es una decisión revisable: si cambia, se cambia aquí y en la especificación de `agroya-web` (`docs/especificacion/`, ruta local `/Applications/MAMP/htdocs/agroya-web`; la lista exacta de estados, reglas y recursos está en `negociacion-contrato.md`), no en el código solamente.

## Roles

| Rol | Qué hace | Superficie |
|---|---|---|
| Cliente | Publica la solicitud con su precio, compara y elige ofertas, ve el contrato en ejecución y el chat, marca «Trabajo terminado» o rescinde, califica; debe estar aprobado | Flavor `cliente` (en línea) |
| Proveedor | Ve el mapa de solicitudes abiertas, ofrece, ve sus contratos con el contacto del cliente, chatea, rescinde, ajusta sus avisos de nuevas solicitudes (filtros) y su disponibilidad (a mano) | Flavor `operador` (en línea) |
| Proveedor independiente / dueño de drones / operador propio de Agrocom | Se registra con datos de la persona y del dron con fotos; opera tras aprobación; compite en igualdad | Flavor `operador` |
| Admin / personal de oficina | Personal de Agrocom: verifica y aprueba clientes y proveedores y drones con sus fotos, modera calificaciones, resuelve reclamos | Panel web de `agroya-web` |

Cada app admite un solo tipo de cuenta, con su propio usuario, verificación y aprobación; una persona tiene a lo sumo una cuenta de cada tipo y el teléfono es único por tipo de cuenta, con un correo de respaldo para recuperar el acceso desde la app con un código (ADR 0024). Quien ya es cliente y se registra como proveedor sube de nuevo todo: no se reutiliza verificación.

## Ciclo de una solicitud

`borrador` → `abierta` → `con_ofertas` → (`en_acuerdo`, opcional, lo marca el cliente) → `adjudicada` → `en_ejecucion` → `finalizada` → `calificada`; además `cancelada` y `disputada`. «Trabajo terminado» lo marca el cliente (`finalizada`); rescindir lleva a `cancelada`. Todo es solicitud por solicitud: no hay contratos ni campañas.

## Negociación

1. El cliente propone un precio por hectárea; la solicitud queda abierta y visible en el mapa del operador.
2. El operador acepta el precio o contraoferta, con el dron que usará, después de ver los lotes y sus fotos. Oferta, contraoferta y cambio de precio admiten la nota opcional «¿Por qué este precio?» (`justificacion_precio`).
3. En cada negociación hay una sola oferta vigente: quien la recibe acepta, contraoferta o rechaza. Hay un máximo de ofertas y la última es definitiva. La oferta vence (24 horas desde que llega a la bandeja del cliente); la solicitud no vence sola.
4. Aceptar la oferta vigente de la contraparte adjudica la solicitud con su precio acordado; las demás ofertas se cierran.
5. No hay asignación automática, zonas, radios, precio de referencia ni sanciones automáticas: el cliente elige. Hay prioridad solo en el aviso y en el orden sugerido: los avisos salen por oleadas desde el servidor (propios y mejor calificados primero, a nadie dos veces) y las ofertas se ordenan por defecto con los propios primero y luego por calificación.
6. La negociación es asíncrona: cada aceptación llega a una bandeja del cliente (hasta 3 conversaciones a la vez); las demás esperan en una cola que el cliente no ve y pasan a la bandeja, por prioridad, cuando él rechaza o cierra una conversación. Ofertar no oculta la solicitud a los demás: solo el cliente la detiene marcándola «En acuerdo». El operador ve «Tu oferta está en cola» o «El cliente la está viendo», nunca posiciones ni datos de otros. En una empresa ofrece el encargado, que puede delegar la oferta a operadores concretos. Un dron que no cumple lo pedido puede ofertar y se le marca al cliente.
El detalle de reglas y casos límite lo mantiene el agente `negociacion-ofertas`.

## Qué ve cada parte

- Antes de ofertar, el operador ve lotes, hectáreas, cultivo, accesos, observaciones y fotos del terreno; no ve datos del cliente ni las ofertas de otros operadores.
- El cliente ve por oferta el precio, la calificación y el dron con fotos aprobadas, y qué requisito no cumple. No hay distancia calculada.
- Los datos de contacto se entregan solo tras adjudicar. La app no comparte la ubicación del operador.

## Reglas de red

- **Toda acción de mercado requiere red**: ofertar, contraofertar, aceptar, rechazar, retirar, rescindir, terminar y calificar los confirma el servidor; nada se encola.
- **No se registra lo que ocurre en el lote**: no hay inicio, avance, fotos de avance, cierre con hectáreas ni outbox.
- Las dos apps leen de la red con caché de lectura y muestran estados de carga, error, sin red y reintento.

## Calificaciones

Tras terminar o rescindir, cada parte califica a la otra durante 7 días. El cliente califica al proveedor en un registro propio. El proveedor solo ve su calificación; no la edita. El admin modera (oculta o corrige abusos con motivo y autor). El proveedor califica al cliente en un registro privado aparte. Una calificación confirmada no se reescribe: se agrega un registro de moderación.

## Dinero

La app no cobra ni calcula comisión. Precio acordado al adjudicar; monto acordado = hectáreas solicitadas × precio acordado, que calcula el servidor; al terminar el trabajo es el monto final y la app lo muestra como monto a pagar fuera de ella. Dinero y hectáreas usan siempre un tipo decimal exacto, nunca `double`.

## Cancelación y rescisión

Cancelar es gratuito y sin registro antes de adjudicar. Tras adjudicar, `cancelar` y `cancelar-proveedor` responden `usar_rescindir`: la única salida es **rescindir** (cliente o proveedor, en `adjudicada` o `en_ejecucion`, con motivo de 10 a 500 caracteres). A quien rescinde se le registra una penalización que cuenta como 1 estrella en su promedio, en un registro propio; sin penalidad en dinero ni restricción automática.

## Pendiente por decidir (no vigente)

Reserva automática del periodo con fecha fin referencial, operador «Ocupado» en ese periodo, alarmas «hoy comienza tu labor», mínimo de 3 fotos de dron y de propiedad y «exigir fotos».

## Alta y aprobación

- Cualquiera se registra y entra; el cliente y el proveedor se verifican desde la app (selfie con cámara y documento de identidad) y un admin aprueba cada cuenta antes de que publique, acepte, ofrezca o vea el mapa; el proveedor no aprobado ve solo un contador de solicitudes abiertas (sin lotes, clientes ni ubicación). El proveedor registra además la persona y su dron con fotos.
- Una cuenta creada por la oficina puede venir aprobada («verificada por la oficina»).
- El auxiliar no es usuario de la app (ADR 0021).

## Lo que no existe

Contratos, campañas, inventario, mantenimiento, planilla ni contabilidad internos. De mantenimiento solo se conservan los ciclos de batería, dentro del dron.

## Quién decide qué

Regla nueva de producto: `producto-marketplace`. Negociación de ofertas: `negociacion-ofertas`. Verificación, abuso y privacidad: `confianza-seguridad`. Una regla que cambia el backend se pide a `agroya-web` con `docs/gestion/solicitud-api-<tema>.md` y se anota en `docs/gestion/brechas-api.md`.
