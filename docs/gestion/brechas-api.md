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
| La dosis como campo propio. Hay `productos` (códigos), `tipo_insumo` y `producto_indicado` (texto libre). | Lo escrito a mano que no es del catálogo viaja en `producto_indicado`; `tipo_aplicacion` (obligatorio) se deduce de los productos. |
| Fecha de creación de la solicitud en la lista. | Usa el historial (detalle) o `publicada_en`. |
| Última actividad de cada solicitud (`updated_at` o la fecha del último cambio de estado) en la lista `GET /api/solicitudes`, que ordena de la más nueva a la más vieja por creación y solo trae `historial` en el detalle. | El carrusel «Mis campos» del inicio ordena las propiedades por su solicitud más nueva según el orden de la lista, y «Recientes» muestra las terminadas en ese mismo orden. |
| Fecha de finalización de la solicitud (`finalizada_en`) en la lista. | «Recientes» del inicio muestra la fecha de finalización si el historial la trae y, si no, el inicio de la ventana (`ventana_desde`). |
| Contorno del terreno cuando `geometria` es nula o un `Point` (la propiedad se marca con un punto). | Dibuja un cuadrado de reserva con la superficie del terreno, centrado en el punto marcado o, sin geometría, en el centro de la zona, solo para ubicarlo en el mapa. |
| Catálogo de cultivos sugeridos. | Lista fija en la app. |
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
| `contacto` de `GET /api/legal/vigentes` (correo, teléfono y WhatsApp de soporte) | El registro usa de esa respuesta solo las versiones, las páginas y la edad mínima (`nucleo/legal`); el contacto iría en la ayuda del menú ⋮ y en Privacidad y datos. |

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

## Publicar solicitud, propiedades y calificaciones del cliente

La app envía y lee los campos propios del contrato: en `POST /api/terrenos`, `uuid_cliente` (nace al abrir «Agregar propiedad» y se reutiliza en los reintentos), `geometria` `Point`, `limpieza` y `distancia_hacienda_km` (cadena decimal, hasta dos decimales); en `POST /api/solicitudes`, `tipo_insumo`, `productos` (códigos), `numero_aplicaciones`, `limpieza`, `distancia_hacienda_km` y, si es urgente, `fecha_limite` y `motivo_urgencia`. `observaciones` lleva solo lo que escribe el cliente. Los productos se leen de `GET /api/catalogos/productos`, con el catálogo empaquetado (`CatalogoProductos`, mismos códigos) como respaldo sin red. «Mis calificaciones» lee `GET /api/clientes/mi/calificaciones`: el resumen y las reseñas que dejaron los pilotos (`resenas`, ADR 0051 de `agrocom-api`), mapeadas como las que recibe el piloto (`MapeoCalificacion`: `solicitud_id`, `autor.nombre`, `estrellas`, `comentario`, `creada_en`). La app lee solo la primera página (20 reseñas, las más recientes) y todavía no muestra las `etiquetas`, como tampoco las muestra el piloto. Un terreno registrado antes de la geometría `Point` todavía trae su ubicación como «Ubicación: lat, lng» en `referencias_acceso`, y la app la sigue leyendo de ahí.

Esos campos están en la rama `feature/cliente-publicar-propiedades` de `agrocom-api`; hasta que entre a `develop`, las pruebas usan sus ejemplos copiados en `test/fixtures/api_cliente/`.

| Falta en la API | Qué hace la app hoy |
|---|---|
| Que la app lea `GET /api/catalogos/urgencia` (tope de la fecha límite, `dias_sugerencia` y motivos) | El contrato ya lo publica; la app usa los mismos valores fijos en `ReglasSolicitud` (14 días, sugerencia a 2 días) y `MotivoUrgencia` (códigos iguales a los del catálogo). Leerlo de la red queda pendiente en la capa de presentación |
| Un objeto `urgencia` en la solicitud (insignia «Urgente · faltan N días» calculada por el servidor) | La solicitud trae `urgente`, `fecha_limite` y `motivo_urgencia`; el flavor cliente no muestra la insignia en sus listas |
| `PUT /api/solicitudes/{id}/ajustes` para relanzar o ajustar una solicitud publicada (horario, urgencia, otros departamentos) | No hay pantalla de ajustes de una solicitud publicada |
| El filtro `urgentes` en la lista de solicitudes abiertas del piloto | Sin filtro «solo urgentes» |
| Una foto por propiedad para la tarjeta | Foto decorativa por cultivo (`ImagenesCampo.deCultivo`), que no identifica el terreno |
| `limpieza`, `distancia_hacienda_km`, `tipo_insumo`, `productos`, `numero_aplicaciones` y la urgencia en el catálogo de sincronización del piloto (`servicios_asignados`) | El piloto no los ve en su servicio adjudicado sin red; agregarlos es una migración de `drift` y un cambio en `nucleo/sync` (revisión línea por línea) |
| La anticipación máxima de la fecha deseada como dato del catálogo (hoy solo la describe `ventana_desde`: 365 días) | La app ofrece de mañana a 365 días (`ReglasSolicitud.anticipacionMaximaDias`); si el servidor cambia el tope, su rechazo llega como mensaje |
| Errores por campo de `geometria` y `distancia_hacienda_km` en el formulario de la propiedad | Un `422` de esos campos se muestra como mensaje general del servidor |

## Inicio del cliente (1b)

El inicio lee `GET /api/clientes/mi` (nombre y `estado` de aprobación), `GET /api/solicitudes`, `GET /api/notificaciones` (avisos y `no_leidas`) y `GET /api/terrenos`. Lo que el diseño muestra y el contrato no entrega:

| Falta en la API | Qué hace la app hoy |
|---|---|
| La URL de la foto de perfil propia en `GET /api/auth/sesion` o en `GET /api/clientes/mi` (hoy solo llega al subirla con `PUT /api/perfil/foto`) | El avatar del inicio muestra las iniciales; en la demo, un avatar ilustrado de relleno (`avatarDemo`) |
| Un resumen de propiedades (cantidad y hectáreas totales, y por cultivo) | La app suma con `Decimal` las hectáreas de `GET /api/terrenos` y agrupa por cultivo; si `terrenos` no responde, «Mis campos» no aparece |
| Una foto por propiedad o por cultivo para las tarjetas | Fotos decorativas por cultivo empaquetadas en la app (`ImagenesCampo.deCultivo`), que no identifican el terreno |
| Los endpoints de verificación de identidad del cliente (selfie y documento), destino del aviso de cuenta sin aprobar | El aviso explica el estado y bloquea «Publicar solicitud», sin enlace; el servidor responde `403 cuenta_no_aprobada` si se intenta |
