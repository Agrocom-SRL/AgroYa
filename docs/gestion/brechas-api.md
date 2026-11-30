# Brechas de la API vistas desde la app

Lo que una pantalla necesita y el contrato (`agrocom-api`, `docs/api/openapi.yaml`) todavía no entrega. La app no inventa endpoints: degrada la pantalla y lo deja anotado aquí. Cada fila se elimina cuando el contrato lo cubre.

## Flavor cliente

| Falta en la API | Qué hace la app hoy |
|---|---|
| Varios terrenos en una solicitud. `POST /api/solicitudes` recibe un solo `terreno_id`. | Una solicitud por terreno: quien tiene varios lotes en una propiedad registra un terreno por lote y publica una solicitud por cada uno. |
| El teléfono y los datos de contacto del piloto adjudicado en la solicitud. `GET /api/solicitudes/{id}` solo trae `proveedor_id`. | El nombre del piloto sale de la oferta adjudicada (`GET /api/ofertas/{id}`); el contacto es el chat. |
| El número de ofertas vigentes en la lista de solicitudes. | Una lectura de las ofertas por cada solicitud abierta o con ofertas al cargar la lista. |
| Si el cliente ya calificó, en la lista de solicitudes. | Una lectura de calificaciones por cada solicitud calificada al cargar la lista. |
| Edición de una solicitud (`PUT /api/solicitudes/{id}`), descrita en `negociacion-contrato.md` pero ausente de `openapi.yaml`. | El precio se cambia con `POST /api/solicitudes/{id}/precio`. |
| La ruta de las fotos aprobadas del dron en la oferta. `proveedor.dron.fotos` llega vacío en los datos de demostración. | Muestra las fotos cuando traen `url`; si no, solo marca, modelo y capacidad. |
| Dosis, producto y tipo de aplicación como campos. Solo hay `producto_indicado` (texto) y `tipo_aplicacion`. | El producto viaja como texto escrito o elegido; el tipo de aplicación se deduce del producto. |
| Fecha de creación de la solicitud en la lista. | Usa el historial (detalle) o `publicada_en`. |
| Última actividad de cada solicitud (`updated_at` o la fecha del último cambio de estado) en la lista `GET /api/solicitudes`, que ordena de la más nueva a la más vieja por creación y solo trae `historial` en el detalle. | El carrusel «Mis campos» del inicio ordena las propiedades por su solicitud más nueva según el orden de la lista, y «Recientes» muestra las terminadas en ese mismo orden. |
| Fecha de finalización de la solicitud (`finalizada_en`) en la lista. | «Recientes» del inicio muestra la fecha de finalización si el historial la trae y, si no, el inicio de la ventana (`ventana_desde`). |
| Contorno del terreno cuando `geometria` es nula. | Dibuja un cuadrado de reserva centrado en el punto del terreno, con la superficie del terreno, solo para ubicarlo en el mapa. |
| Catálogo de productos y cultivos sugeridos. | Listas fijas en la app. |
| Calificaciones que el proveedor da al cliente (son privadas por diseño). | Solo se muestra el promedio y el conteo de la ficha del cliente. |
| Perfil público del piloto (pantalla 19): licencia verificada, servicios completados, hectáreas fumigadas, años en la plataforma, reseñas con comentario y auxiliar. La oferta solo trae `proveedor.{nombre, foto_url, calificacion, tasa_cancelacion, dron}`. | La pantalla muestra nombre, foto, calificación, número de calificaciones, cancelaciones y dron con año y capacidad. No inventa el chip «Licencia verificada» ni la sección de reseñas. |
| Preferencias de aviso del cliente (`/api/notificaciones/preferencias` existe; el flavor cliente no tiene repositorio). | El perfil del cliente no ofrece el interruptor «Avisos de ofertas». |
| Hectáreas fumigadas del cliente (estadística del perfil 17). | El perfil muestra lotes, servicios y calificación como cliente. |
| Marcar un aviso del inicio como leído desde la tarjeta. | Descartar un aviso solo lo oculta en la sesión. |
| Ofertas sin datos personales antes de adjudicar. `GET /api/solicitudes/{id}/ofertas` manda `proveedor.nombre` y `proveedor.foto_url` antes de adjudicar. | El comparador no los muestra: cada piloto es «Piloto A», «Piloto B»… y lo que se ve es calificación, dron, tipo y precio. Conviene que el servidor deje de enviarlos hasta adjudicar. |
| Trabajos completados del proveedor en la oferta. El diseño muestra «(n.º de trabajos)» junto a la calificación; la oferta solo trae la cantidad de calificaciones. | Muestra la cantidad de calificaciones entre paréntesis y el lector de pantalla dice «trabajos calificados». |
| La foto de perfil del piloto adjudicado en `GET /api/solicitudes/{id}` (seguimiento y chat). | Seguimiento y chat muestran las iniciales del piloto; en la demo, un avatar ilustrado de relleno (`avatarDemo`), solo después de adjudicar. |
| Entrega en tiempo real de mensajes y de ofertas. | Sondeo corto con la pantalla abierta (5 s el chat, 15 s el seguimiento, 20 s las ofertas); el contrato por cursor permite cambiar el transporte sin tocar los repositorios (ADR 0017). |

## Datos listos, pantalla pendiente

La capa de datos ya cubre estas rutas (ADR 0020); falta la pantalla que las use.

| Ruta | Pantalla que falta |
|---|---|
| `PUT` y `DELETE /api/perfil/foto` | Elegir, cambiar y quitar la foto de perfil en la cuenta (cliente) y en el perfil (piloto); mostrarla en la tarjeta del proveedor de la oferta. |
| `POST` y `DELETE /api/terrenos/{id}/fotos` | Galería de fotos del terreno al crearlo o editarlo (cliente); verlas en el detalle de la solicitud abierta (piloto). |
| `GET` y `POST /api/solicitudes/{id}/pago-confirmado` | «Ya recibí el pago» del proveedor titular en el servicio finalizado; el cliente ve el pago confirmado en el seguimiento. |
| `POST /api/dispositivos` y `DELETE /api/dispositivos/{token}` | Sin pantalla: se llaman al iniciar y cerrar sesión cuando exista un proveedor de push que entregue el token. |

## Piloto: datos que llegan del catálogo y no se guardan

| Falta | Qué hace la app hoy |
|---|---|
| `contacto.cargo` y `contacto.empresa` de `servicios_asignados` (catálogo del piloto, PR #349 de la API). La tabla local `servicio_adjudicado` solo guarda `contacto_nombre` y `contacto_telefono`, y `ejecucion_sync_engine.dart` solo lee esos dos. Agregar las columnas es una migración de `drift` y un cambio en `nucleo/sync`, que esta fase no toca. | El dominio `ServicioLote` ya admite `contactoCargo` y `contactoEmpresa` y la pantalla del servicio los muestra cuando llegan (la demo los trae); con datos reales de `drift` quedan vacíos hasta que se agreguen las columnas (revisión línea por línea del dueño). |

## Chat y precio final (dependen de PR de la API)

La app consume `tipo`, `evento`, `url` y `bytes` de los mensajes, `POST /api/solicitudes/{id}/mensajes/fotos` y `GET /api/mensajes/{id}/archivo` (PR #354 de `agrocom-api`), y `GET /api/solicitudes/{id}/precio-final` y `POST …/precio-final/confirmar` (PR #353). Hasta que entren a `develop`, las pruebas usan los ejemplos de esos PR copiados en `test/fixtures/api_cliente/`.

## Tiendas: eliminación de cuenta, reportar y bloquear (ADR 0025)

Lo que el contrato (`docs/api/openapi.yaml` de `agrocom-api`) todavía no entrega. Hasta que exista, las pantallas no se publican en las tiendas y trabajan contra los ejemplos de `docs/api/ejemplos/` o el modo demo.

| Falta en la API | Qué hace la app hoy |
|---|---|
| `GET/POST /api/cuenta/eliminacion`, `/codigo` y `/cancelar`, con `409 eliminacion_bloqueada` y sus `motivos`, y `403 cuenta_en_eliminacion` con la sesión de gracia | La opción «Eliminar mi cuenta» no existe; en demo, un repositorio de demostración con los motivos fijos |
| `cuenta.eliminacion` en `GET /api/auth/sesion` (estado y fecha de ejecución) | La app no distingue una cuenta en proceso de eliminación |
| `POST /api/solicitudes/{id}/mensajes/{mensaje}/reportar`, `/chat/reportar` y `/evidencias/{foto}/reportar`, con el catálogo de motivos | El chat no ofrece «Reportar» |
| `GET/POST /api/bloqueos` y `DELETE /api/bloqueos/{id}` | El chat no ofrece «Bloquear» ni hay «Cuentas bloqueadas» |
| `mensaje_no_permitido` (filtro) en el envío y en el resultado `rechazado` de la sincronización | El mensaje se envía sin filtro del servidor |
| El adjunto de ubicación en `POST /api/emergencias` y `POST /api/incidencias` del cliente (la ubicación del terreno la pone el servidor) | El botón de auxilio no existe en la app |

## Publicar solicitud: terreno, producto y aplicaciones

La app del cliente ya pide estos datos; el contrato todavía no los tiene. Hasta entonces viajan como líneas de texto en `observaciones` (y la ubicación en `referencias_acceso`), para que el piloto los lea antes de ofertar.

| Falta en la API | Qué hace la app hoy |
|---|---|
| `limpieza` del terreno (`limpio`, `algunos_obstaculos` o `muchos_obstaculos`, catálogo de HU-73) en la solicitud | Primera línea de `observaciones`: «Terreno limpio.», «Terreno con algunos obstáculos.» o «Terreno con muchos obstáculos.» |
| `distancia_hacienda_km` (decimal, opcional) en la solicitud | Línea «Distancia desde la hacienda: N km.» en `observaciones` |
| `tipo_insumo` (`liquido` o `solido`; existe en el dominio de `agrocom-api`, `TipoInsumo`, pero no en el contrato de la solicitud) y `numero_aplicaciones` en la solicitud | Líneas «Producto líquido/sólido.» y «Aplicaciones: N.» en `observaciones`. La app ofrece de 1 a 3 aplicaciones (`ReglasSolicitud.aplicacionesMaximas`); si el servidor valida otro rango cuando exista el campo, manda el servidor |
| `producto_indicado` como lista (los productos se marcan en casillas) | Los productos marcados se envían unidos por coma en `producto_indicado` |
| Geometría `Point` en `POST /api/terrenos` (hoy solo `Polygon` o `MultiPolygon`) | La propiedad nueva se marca con un punto; el terreno se crea sin `geometria` y la ubicación va como «Ubicación: lat, lng» en `referencias_acceso` |
| `fecha_limite` y `motivo_urgencia` en `POST /api/solicitudes` (solo existe `urgente`) y el catálogo `GET /catalogos/urgencia` (tope de la fecha límite, `dias_sugerencia` y motivos), ADR 0023 | `urgente` viaja tal como lo declara el cliente (nunca se deduce de la fecha). La fecha límite y el motivo van como primera línea de `observaciones` («Urgente: fecha límite 2026-11-27, por plaga.»). El tope (14 días), el umbral de la sugerencia (2 días) y los motivos (Plaga, Siembra, Cosecha, Clima, Otro) son valores por defecto en `ReglasSolicitud` y `MotivoUrgencia` |
| Catálogo de productos por tipo de insumo (HU-79): sólido = fertilizante, semilla de pasto; líquido = insecticida, herbicida, fungicida, fertilizante, coadyuvante, antiespumante. El enum `tipo_aplicacion` solo tiene herbicida, insecticida, fungicida, fertilizante_foliar, desecante y otro | Catálogo fijo en la app (`CatalogoProductos.porTipo`). Los nombres marcados viajan unidos por coma en `producto_indicado`; `tipo_aplicacion` se deduce de ellos (herbicida antes que insecticida, fungicida y fertilizante). Fertilizante líquido va como `fertilizante_foliar`; todo insumo sólido (fertilizante granulado, semilla de pasto) y coadyuvante o antiespumante solos van como `otro` |
| La anticipación máxima de la fecha deseada como dato del catálogo (hoy solo la describe `ventana_desde`: 365 días) | La app ofrece de mañana a 365 días (`ReglasSolicitud.anticipacionMaximaDias`) en el calendario de año, mes y día; si el servidor cambia el tope, su rechazo llega como mensaje |

## Propiedades del cliente (1d y 1e)

La pestaña Propiedades lee `GET /api/terrenos` y «Agregar propiedad» registra con `POST /api/terrenos`. Lo que el diseño muestra o pide y el contrato no tiene:

| Falta en la API | Qué hace la app hoy |
|---|---|
| La limpieza del terreno (`limpio`, `algunos_obstaculos` o `muchos_obstaculos`) en `Terreno` y `TerrenoEntrada`. `acceso_dificil` no es lo mismo. | Solo la demo lo guarda y lo muestra («Terreno limpio» / «Algunos obstáculos» / «Muchos obstáculos»). Con la API la tarjeta no muestra esa línea y el valor elegido no se envía al registrar la propiedad (sí viaja en las `observaciones` de una solicitud). |
| La distancia desde la hacienda (km) en `Terreno` | Solo en la demo; con la API no se envía al registrar la propiedad (sí en las `observaciones` de una solicitud). |
| La ubicación como punto al leer y al registrar (geometría `Point`) | Se envía y se lee como primera línea de `referencias_acceso` («Ubicación: lat, lng»); el resto de esa línea es cómo se llega. Un terreno sin esa línea ni `geometria` se ubica en el centro de su zona. |
| Una foto por propiedad para la tarjeta | Foto decorativa por cultivo (`ImagenesCampo.deCultivo`), que no identifica el terreno |
| Una clave de idempotencia en `POST /api/terrenos` | El botón no acepta un segundo toque mientras guarda; un reintento tras perder la respuesta puede crear el terreno dos veces |

## Inicio del cliente (1b)

El inicio lee `GET /api/clientes/mi` (nombre y `estado` de aprobación), `GET /api/solicitudes`, `GET /api/notificaciones` (avisos y `no_leidas`) y `GET /api/terrenos`. Lo que el diseño muestra y el contrato no entrega:

| Falta en la API | Qué hace la app hoy |
|---|---|
| La URL de la foto de perfil propia en `GET /api/auth/sesion` o en `GET /api/clientes/mi` (hoy solo llega al subirla con `PUT /api/perfil/foto`) | El avatar del inicio muestra las iniciales; en la demo, un avatar ilustrado de relleno (`avatarDemo`) |
| Un resumen de propiedades (cantidad y hectáreas totales, y por cultivo) | La app suma con `Decimal` las hectáreas de `GET /api/terrenos` y agrupa por cultivo; si `terrenos` no responde, «Mis campos» no aparece |
| Una foto por propiedad o por cultivo para las tarjetas | Fotos decorativas por cultivo empaquetadas en la app (`ImagenesCampo.deCultivo`), que no identifican el terreno |
| Los endpoints de verificación de identidad del cliente (selfie y documento), destino del aviso de cuenta sin aprobar | El aviso explica el estado y bloquea «Publicar solicitud», sin enlace; el servidor responde `403 cuenta_no_aprobada` si se intenta |
