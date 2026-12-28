# ADR 0018 — El operador: negociación y contratos en línea

**Estado:** Aceptada (decisión revisable), actualizada por los ADR 0023 y 0030 · **Serie:** ADR propios de `AgroYa` · Desarrolla el ADR 0016 para el flavor `operador`.

## Contexto

El operador decide dónde ofertar mirando un mapa y negocia el precio por hectárea con el cliente. Una vez adjudicado el servicio, el trabajo en el lote queda entre las partes (ADR 0030); la app le muestra el contrato y el chat. Todo es en línea.

## Decisión

### Negociación: llamadas directas

`lib/operador/negociacion/` (con `domain/`, `data/` y `presentation/`) concentra el mapa de solicitudes abiertas, el detalle previo a ofertar, la primera oferta, mis ofertas, el chat y los avisos.

- **Mapa.** Google Maps (ADR 0032) con un marcador por solicitud (lleva el precio por hectárea escrito) y filtros por departamento, hectáreas, precio, fecha y cultivo, y orden por más reciente, precio, hectáreas o fecha deseada. No hay zonas, resumen por zona ni distancia, y la consulta no envía la posición del operador (ADR 0023).
- **Oferta.** Aceptar el precio propuesto o contraofertar el propio, con la nota opcional «¿Por qué este precio?». La clave `uuid_cliente` nace en el dispositivo al primer intento y se conserva si la respuesta se pierde: reenviar devuelve la misma oferta. Una respuesta del servidor cierra el intento y el siguiente nace con otra clave.
- **Mis ofertas.** Ordenadas por quién tiene el turno. La app habilita solo lo que cada oferta permite (`autor`, `estado`, `es_definitiva`) y traduce `oferta_no_vigente`, `solicitud_ya_adjudicada` y `equipo_no_disponible` a un texto que dice qué pasó; después recarga.
- **Chat.** Texto de hasta 1000 caracteres con `uuid_cliente` por mensaje. Se actualiza sin consulta periódica propia: los mensajes nuevos llegan por el canal en vivo (`mensaje.nuevo` en `private-conversacion.{solicitud}.{proveedor}`) y, sin socket, por el aviso de `BusDeCambios`, que hace releer la conversación (enmienda del 2026-12-09, ADR 0035). Sin servicio en segundo plano.
- **Avisos.** El interruptor de nuevas solicitudes, sus filtros (departamentos que no acepta, hectáreas mínimas y tipos de aplicación que no quiere) y la disponibilidad se guardan en el servidor, que decide por oleadas a quién avisar. La app no arma avisos locales: los de nuevas solicitudes llegan por la lista de notificaciones y el push. El permiso de notificaciones se pide al activar el interruptor.

### Contratos: en línea

`GET /api/proveedores/mi/servicios` lista los contratos del operador (o de su empresa): la solicitud con sus lotes, el precio acordado, el contacto del cliente, el periodo y el chat. La pantalla lee del repositorio de red con una caché liviana de lectura; sin red muestra «sin conexión» y ofrece reintentar. El operador puede **rescindir** un contrato `adjudicado` o `en_ejecucion` con un motivo de 10 a 500 caracteres, después de un aviso que dice que se registra una penalización que cuenta como 1 estrella en su promedio; el servidor decide y la app muestra su respuesta (ADR 0030). No marca inicio, avance ni cierre: el trabajo en el lote lo acuerdan las partes y el cliente marca «Trabajo terminado».

La disponibilidad («Disponible», «Ocupado» o «En trabajo») la cambia a mano: «En trabajo» y «Ocupado» no reciben avisos de nuevas solicitudes y su oferta espera en la cola.

### Acceso y registro

Inicio de sesión por usuario y contraseña (`POST /api/auth/token`, nunca correo). El login no lleva rol: declara la app `operador` y solo entran cuentas de proveedor; una cuenta de cliente recibe `tipo_de_cuenta_incorrecto` (ADR 0024). El token vive solo en almacenamiento seguro y un `401` devuelve al ingreso.

El alta del operador independiente tiene tres pasos: datos de la persona, dron (marca, modelo y capacidad del tanque) y fotos del dron (libres, al menos una, desde la cámara o la galería; ADR 0054). Cada foto se comprime a menos de 300 KB con una escalera de calidad y lado; si ninguna pasada alcanza, no se sube. El envío hace cuenta → sesión → dron → fotos y, si falla a medias, reintentar retoma desde el paso que faltó sin crear nada dos veces. Termina en «en revisión»: sin aprobación de un administrador no se ve el mapa. El alta incluye además la verificación de identidad de la persona (selfie con cámara y documento, ADR 0024).

## Consecuencias

- La rescisión y la negociación con red son críticas: se anotan para la revisión línea por línea (ver `CLAUDE.md`).
- El perfil de una cuenta que es operador de un tercero (cuenta de proveedor con `rol_en_proveedor: operador`, sin proveedor propio) muestra a la persona y su reputación, sin drones: `proveedores/mi` le responde `403`.
- Pendiente de contrato: la vida útil de la batería por dron (la app usa un valor fijo para dibujar el desgaste). Las hectáreas por mes del perfil ya se suman en la app desde `GET /api/proveedores/mi/servicios` (2026-12-28).
- Pendiente de producto: agregar un dron después del alta.
