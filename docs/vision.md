# Visión del producto — `AgroYa`

Este documento orienta a quien empieza a trabajar en este repo. Describe el producto, las dos superficies móviles y lo que cada una hace. Las reglas de trabajo están en `CLAUDE.md`; las decisiones de arquitectura, en `docs/decisiones/`; el contrato de API, en `docs/api/openapi.yaml` de `agroya-web` (ruta local: `/Applications/MAMP/htdocs/agroya-web`), con los estados, reglas y recursos de la negociación en `docs/especificacion/negociacion-contrato.md` de ese repo. Si este documento y el contrato no coinciden, manda el contrato.

## Qué es AgroYa

AgroYa (producto de Agrocom) es un **marketplace de servicio de fumigación con drones** donde el precio se negocia entre quien pide el servicio y quien lo hace. Un cliente publica una solicitud sobre su propiedad con un precio por hectárea; los operadores la ven en un mapa y aceptan ese precio o proponen el suyo; el cliente compara las ofertas y elige. Los drones son los «vehículos».

- **Clientes**: dueños de campo o sus encargados. Publican, negocian, ven su contrato y califican servicios.
- **Proveedores**: operadores de Agrocom, operadores independientes y dueños de drones. Compiten en igualdad.
- **Dos apps, dos tipos de cuenta.** El cliente usa la app `cliente` y el proveedor la app `operador`; cada una admite un solo tipo de cuenta, con su propio usuario, verificación y aprobación. Cualquiera se registra y entra a su app, pero no publica, ofrece ni acepta hasta estar aprobado (ADR 0024). Un cliente que quiere ser proveedor se registra de nuevo en la app `operador`; una misma persona tiene a lo sumo una cuenta de cada tipo.
- **Agrocom**: capta clientes, es el nexo entre ambos lados y el registro del estado y del resultado; además es proveedor propio. La app conecta al cliente que quiere un servicio con el operador que lo ofrece, registra el acuerdo previo del precio y el resultado. Agrocom no es responsable del avance ni de la ejecución: lo operativo en el lote (cómo se trabaja, cuándo se vuela) lo acuerdan en persona el cliente y el operador (ADR 0030). La app no cobra: el pago se hace fuera de ella.

### Negociación

El cliente propone un precio por hectárea. El operador, antes de ofertar, revisa el estado de la propiedad (ubicación marcada, hectáreas, cultivo, accesos, observaciones y fotos), y acepta el precio o contraoferta con el dron que usará. El cliente recibe varias ofertas, las compara por precio, calificación y dron (el orden recomendado pone primero a los proveedores propios de Agrocom y luego a los mejor calificados, y el cliente lo cambia), y acepta una, contraoferta o rechaza. La distancia no se calcula: se acuerda en la negociación. En cada negociación hay una sola oferta vigente y hay un máximo de ofertas; aceptar la oferta vigente de la contraparte adjudica la solicitud y cierra las demás. Todo lo decide y valida el servidor; la app muestra y envía.

## Las dos superficies móviles

Un solo código Flutter, dos flavors (ADR 0009, ADR 0021):

| Flavor | Quién lo usa | Qué hace | Conectividad |
|---|---|---|---|
| `cliente` | Dueño del campo o encargado | Registrarse y verificarse, marcar propiedad y lotes en el mapa, publicar una solicitud con su precio por hectárea, comparar y elegir ofertas, ver el contrato, chatear, rescindir, marcar «Trabajo terminado», calificar | En línea |
| `operador` | Operador o proveedor (control remoto del dron o celular) | Registrarse y verificarse con sus datos y los de su dron con fotos, ver el mapa de solicitudes abiertas, ofertar, ajustar sus avisos y su disponibilidad, ver sus contratos con el contacto y el chat, rescindir, calificar | En línea |

Las superficies web (panel admin y motor del marketplace) viven en `agroya-web`: verificación y aprobación de clientes y proveedores, aprobación de drones con sus fotos, moderación de calificaciones, reclamos y métricas.

### Todo es en línea

- **Negociar, rescindir, terminar y calificar requieren red.** Ofertar, contraofertar, aceptar, rechazar, retirar, rescindir, marcar «Trabajo terminado» y calificar van directo a la API; la adjudicación la confirma el servidor (ADR 0016 y 0030).
- **No hay trabajo sin señal que proteger.** La app no registra lo que ocurre en el lote: no hay outbox ni registros del dispositivo pendientes de subir.
- **La app abre con la última lista conocida** y avisa claramente cuando no hay conexión, con una salida clara.

## El recorrido de un servicio

1. **Publicación.** El cliente marca su propiedad y sus lotes en el mapa, elige el departamento y la provincia, escribe el municipio, declara hectáreas (decimal exacto), cultivo, producto, fecha deseada (puede ser dentro de semanas o meses) y, si pisa una ventana agronómica que se pierde, la marca de **urgente** con su fecha límite y un motivo (la declara él; la app solo sugiere), accesos, observaciones, un requisito de dron si lo necesita y su precio por hectárea. La solicitud viaja con una clave de idempotencia generada en el dispositivo y queda `abierta`.
2. **Mapa de solicitudes.** El operador ve las solicitudes abiertas que le corresponden en un mapa, con filtro por departamento, hectáreas, precio, fecha y cultivo; decide si quiere ir y la distancia se acuerda en la negociación. No hay zonas: el único filtro geográfico es el departamento. El operador declara los departamentos donde trabaja y ve las solicitudes de esos departamentos; si el cliente las amplió con «Buscar también en otros departamentos», ve también las de otros, marcadas «En otro departamento» (no necesita estar allí: el viaje y el costo se negocian). Si activó las notificaciones y no está «Ocupado» ni «En trabajo», recibe un aviso por oleadas: primero los propios de Agrocom y los mejor calificados que cumplen todos los filtros (del sistema, del cliente y los suyos), luego, anillo por anillo, más proveedores y al final todos los elegibles del alcance autorizado (la súper ola, que no abre sola a otros departamentos), sin avisar dos veces al mismo en un ciclo. Una solicitud urgente aparece con la insignia «Urgente · faltan N días», primero en su lista, con un filtro «solo urgentes» y avisos más frecuentes (el operador puede apagarlos en «Recibir solicitudes urgentes»). Mientras no haya push el aviso se ve dentro de la app (campana y lista). Un proveedor aún no aprobado no ve el mapa: ve solo cuántas solicitudes abiertas hay.
3. **Oferta.** El operador abre el detalle, acepta el precio o contraoferta, y puede explicar su precio en la nota opcional «¿Por qué este precio?». Esa es su **aceptación** y llega a la **bandeja** del cliente (el operador ve «Tu oferta está en cola» o «El cliente la está viendo»); ofertar no oculta la solicitud a los demás operadores, y abrir la pantalla de precios sin enviar nada no cambia nada. La negociación es asíncrona: cada quien responde cuando puede.
4. **Elección.** El cliente conversa con hasta 3 operadores a la vez, compara las ofertas y negocia ronda por ronda hasta que una parte acepta la oferta de la otra. Las demás aceptaciones esperan en una cola que el cliente no ve y pasan a su bandeja, por prioridad, cuando rechaza o cierra una conversación. Cuando la conversación llega a un punto sólido, el cliente marca la solicitud «En acuerdo» y ya no se avisa a más operadores. Si nadie acepta, queda «Esperando operador» (al cliente solo se le avisa cuánto lleva sin respuesta): no se desactiva ni vence, y el cliente la relanza a mano o por el horario que eligió (mínimo 2 días por semana, a lo más uno por día) o la cancela. Un dron que no cumple lo pedido puede ofertar y se le marca al cliente. La solicitud queda `adjudicada` con su precio acordado; se abren los datos de contacto y el chat.
5. **Contrato en ejecución.** Las partes acuerdan en persona cómo trabajan; la app no registra el avance. El cliente ve «Trabajo en marcha»: operador, contacto, dron, precio por hectárea y monto acordado (hectáreas solicitadas por precio), periodo y chat. El operador ve sus contratos con el contacto del cliente y el chat, y cambia a mano su disponibilidad a «En trabajo» para no recibir avisos. Cualquiera de las dos partes puede **rescindir** (`adjudicada` o `en_ejecucion`) con un motivo obligatorio de 10 a 500 caracteres; a quien rescinde se le registra una penalización que cuenta como 1 estrella en su promedio, y la solicitud pasa a `cancelada`. Después de adjudicar, la única salida es rescindir.
6. **Trabajo terminado.** El cliente marca «Trabajo terminado» y la solicitud pasa a `finalizada`. El monto final es el monto acordado, y ambos lo ven como el monto a pagar fuera de la app.
7. **Calificación.** Tras terminar o rescindir, cada parte califica a la otra durante 7 días. El cliente califica al proveedor en un registro propio y la solicitud pasa a `calificada`; el proveedor lo ve y un admin lo modera. El proveedor califica al cliente en otro registro, que el cliente ve como reseña con el nombre visible del autor (ADR 0051 de `agroya-web`). Cualquiera puede abrir un reclamo dentro de su plazo.

Una solicitud sin adjudicar no vence sola: sigue hasta que se adjudica o el cliente la cancela. Cancelar antes de adjudicar no tiene consecuencia; después de adjudicar solo se puede rescindir, con penalización en la calificación y sin penalidad en dinero.

## Proveedores y drones

- El **proveedor independiente se registra solo**, con los datos de la persona (nombres, apellidos, documento, foto de perfil), su **teléfono** y su **correo de respaldo** y los datos del dron (marca, modelo, año, serie, capacidad) con sus fotos; además se **verifica** con una selfie tomada con la cámara en el momento y un documento de identidad (carnet, licencia de conducir o pasaporte). Un admin lo aprueba antes de que vea el mapa y ofrezca. El **cliente se verifica igual** antes de publicar o aceptar ofertas.
- **Una persona, una cuenta de cada tipo, y el teléfono como referencia.** El teléfono es único por tipo de cuenta (el mismo teléfono puede estar en una cuenta de cliente y en una de proveedor) y la persona se identifica además por su documento; si ya tiene una cuenta de este tipo, la app le dice «Ya tienes una cuenta» y la lleva a iniciar sesión, donde le pide lo que le falte. Cada cuenta se verifica y se aprueba por separado y **no se reutiliza nada** de la otra: quien ya es cliente y se registra como proveedor sube de nuevo su selfie y su documento. **Registro por celular, sin usuario ni contraseña** (ADR 0045 y ADR 0082 de `agroya-web`): la persona da su nombre y apellido (guardados solo en el teléfono hasta crear la cuenta) y su celular; el servidor le envía un código por WhatsApp con una plantilla de autenticación, que la app recupera sola en Android (autocompletado de WhatsApp) o pegándolo en iOS («Copiar código»), con el campo manual siempre como respaldo. Recién con el código verificado el servidor crea la cuenta; después se completan el documento, el correo y, en el cliente, la empresa si corresponde. Un número tiene a lo sumo una cuenta por app. Una cuenta existente sin verificar ve un aviso no bloqueante. **Límite:** el teléfono verificado prueba la posesión del número, no la identidad: esa la prueba la aprobación del administrador con selfie y documento.
- **Acceso desde la app, por etapas (ADR 0045).** Hoy las cuentas existentes siguen entrando con usuario y contraseña; después se entrará solo con el celular y el código de WhatsApp, y al final se retiran el usuario, la contraseña y su recuperación. Mientras existan, quien olvida su usuario o su contraseña los recupera desde la misma app con un código de 6 dígitos que elige recibir por WhatsApp, SMS o su correo de respaldo (si un medio no está disponible, la app ofrece otro; no hay página web de restablecimiento). La contraseña tiene un mínimo de 4 caracteres y ninguna otra regla. Con la sesión abierta se cambia la contraseña y se verifica el teléfono con el mismo tipo de código, y desde Seguridad se elimina la cuenta (ADR 0025 y 0027). Al registrarse se aceptan los términos y la privacidad vigentes.
- **Proveedor no aprobado:** no ve el mapa, los lotes, los clientes ni la ubicación; ve solo un contador de solicitudes abiertas («Hay N solicitudes abiertas que no puedes ver hasta que te aprueben»), que puede filtrar por departamento.
- **Operadores de una empresa:** cada operador tiene su cuenta propia vinculada a la empresa; el encargado de la empresa, con su cuenta, gestiona el vínculo y puede liberar al operador para que trabaje por su cuenta con la misma cuenta. El cliente ve quién es el operador solo después de adjudicar. En una empresa ofrece el encargado, que puede delegar la oferta a operadores concretos (opción apagada por defecto; ADR 0023).
- **Empresas:** un cliente o proveedor puede cargar, opcionalmente, logo, NIT, razón social y nombre comercial.
- El **auxiliar no usa la app** (ADR 0021). El proveedor puede anotar, opcionalmente, nombre y celular de las personas de su equipo, solo como información, dentro del formulario del equipo; el cliente ve el equipo completo, con el operador marcado, solo después de adjudicar.
- El **dron es el vehículo**: tiene matrícula, modelo, capacidad, fotos y estado, y pertenece a Agrocom o a un tercero. El cliente ve el modelo y las fotos aprobadas en cada oferta.
- El **documento del proveedor** es solo la **cédula de identidad (obligatoria)**, siempre como foto con la cámara; no se pide la licencia de conducir. Se suben desde su perfil y los revisa el admin.

## Arquitectura

- BLoC feature-first en tres capas (`presentation/`, `domain/`, `data/`) y un `nucleo/` compartido (ADR 0009).
- `cliente/` y `operador/` no se importan entre sí; solo importan de `nucleo/`.
- Cliente HTTP manual sobre `dio` (ADR 0001); decimal exacto para hectáreas y dinero (ADR 0002); configuración de entorno por `--dart-define-from-file` (ADR 0004); versionado SemVer automatizado (ADR 0007).
- Tema claro derivado del logo para `cliente` (ADR 0003) y el lenguaje visual del cliente también en `operador` (ADR 0008 y 0029).
- Sin selector de rol y sin rol en el token: el flavor fija el tipo de cuenta que admite la app y el login lo declara (ADR 0024, que reemplaza al ADR 0005 y concreta el ADR 0021).
- Negociación de ofertas (ADR 0016), alcance sin ejecución en la app (ADR 0030) y mercado sin zonas con avisos por oleadas (ADR 0023).

## Contrato de API

El contrato completo está en `docs/api/openapi.yaml` de `agroya-web`, generado code-first; nunca se edita desde este repo. Los grupos funcionales que la app consume:

| Grupo | Quién lo usa | Conectividad |
|---|---|---|
| Autenticación sin rol (`POST /api/auth/token` con la app de origen, `GET /api/auth/sesion`, que devuelven cuenta, persona y verificación), registro de cliente y de proveedor con persona única y verificación de identidad (selfie y documento) | Los dos flavors | Con red |
| Terrenos, solicitud (publicar, precio, ajustes, relanzar, cancelar), comparador de ofertas, rescindir, finalizar, calificación | `cliente` | Con red |
| Mapa de solicitudes abiertas, detalle, ofertar, contraofertar, aceptar, rechazar, retirar, contratos (`GET /api/proveedores/mi/servicios`), rescindir | `operador` | Con red |
| Mensajes de la solicitud | `cliente`, `operador` | Con red |
| Perfil, documentos, drones y fotos del dron | `operador` | Con red |
| Preferencias de notificación y token de push | `cliente`, `operador` | Con red |

## Publicación en las tiendas y privacidad

Lo que Google Play y la App Store exigen sobre privacidad, eliminación de cuenta, permisos, contenido de usuarios, edad y cuentas para los revisores, el mapa de datos que las apps recogen y el panorama de protección de datos en Latinoamérica están en `docs/politicas/tiendas-y-privacidad.md` de `agroya-web` (`/Applications/MAMP/htdocs/agroya-web`), que es la fuente de verdad, con la decisión en el ADR 0047 de ese repo y el de las apps en el ADR 0025 de este. No es asesoría legal. El dueño decidió ajustarse a lo que las tiendas exigen. Lo que toca a las apps:

- **«Eliminar mi cuenta»** dentro de cada app (Perfil, Privacidad y datos): contraseña y código al correo de respaldo, 7 días para arrepentirse, anonimización de los datos personales en el servidor y una página web para quien no puede entrar. Se conservan, declarados, la selfie y el documento 90 días (12 meses con antecedentes), un registro mínimo antifraude y los servicios y calificaciones sin datos identificables.
- **Reportar y bloquear en el chat.** Reportar un mensaje, la conversación o una foto abre un reclamo de conducta que soporte atiende leyendo solo lo reportado; bloquear cierra el chat y la negociación y oculta las solicitudes del otro, sin romper un servicio adjudicado.
- Textos de propósito de cámara, fotos, ubicación y notificaciones por flavor, con una explicación previa dentro de la app, y permisos de Android por flavor (los dos piden la ubicación solo mientras se usa, para «Usar mi ubicación»); el detalle está en [seguridad/permisos.md](seguridad/permisos.md).
- Enlaces a los términos y la privacidad en el registro y en los ajustes, contacto de soporte visible y declaración de mayoría de edad (18 años).
- Manifiesto de privacidad de iOS, Google Maps y push, que son terceros que hay que declarar. Sign in with Apple no aplica.
- Declaraciones de Data safety y App Privacy para cada app.
- Antes de enviar: dominio, HTTPS y las páginas públicas `/terminos`, `/privacidad` y `/eliminar-cuenta`, trabajo de infraestructura del dueño con su lista de verificación en «Antes de publicar en las tiendas».

## Qué no hace la app

- No procesa cobros ni calcula comisión: el monto acordado se muestra y el pago ocurre fuera de ella.
- No gestiona contratos ni campañas: todo es solicitud por solicitud.
- No administra mantenimiento, inventario, planilla ni contabilidad.
- No decide la negociación ni la moderación; las valida el servidor y el panel admin.
- No registra ni dirige la operación en el lote: inicio, avance, fotos de avance, cierre con hectáreas, sesión de vuelo, mezcla y condiciones las acuerdan las partes en persona; Agrocom no es responsable del avance ni de la ejecución.
- No muestra la ubicación del operador ni su ruta.

**Modelo de negocio, sin decidir.** Cómo lucra Agrocom (una suscripción de acceso a la plataforma, un periodo de gratuidad previo y qué permiten las tiendas) está en exploración en el ADR 0048 de `agroya-web` (`docs/decisiones/0048-modelo-de-negocio-suscripcion-y-periodo-de-gratuidad.md`). Mientras no se decida, las apps no muestran precios, enlaces de pago ni compras; lo que no se cobra en la app es el servicio, y una suscripción de acceso sería otra cosa.

## Decisiones por defecto, revisables

| Decisión | Motivo |
|---|---|
| El panel web admin vive dentro de `agroya-web` | Un solo despliegue y un solo modelo de datos |
| Toda acción de mercado requiere red | La adjudicación, la rescisión y el cierre son acuerdos entre dos partes que el servidor resuelve; no hay trabajo de campo que registrar |
| La app conecta, acuerda y registra el resultado; la ejecución queda entre las partes | Agrocom no es responsable del avance; menos trabajo para el operador; ADR 0030 |
| Rescindir con motivo y penalización de 1 estrella a quien rescinde; después de adjudicar no hay cancelar | No hay un camino sin costo para romper un acuerdo; ADR 0030 |
| Reserva automática del periodo, operador «Ocupado» en ese periodo y alarmas «hoy comienza tu labor»; mínimo de 3 fotos de dron y de propiedad y «exigir fotos» | **Pendiente por decidir:** no es parte del sistema vigente |
| El cliente elige entre las ofertas; no hay adjudicación automática | El cliente decide con precio, calificación y dron; el orden recomendado (propios primero, luego calificación) solo sugiere |
| Los avisos de nuevas solicitudes salen por oleadas desde el servidor y la app no los calcula | Prioridad por tiempo para los propios y los mejor calificados sin avisar dos veces; ADR 0023 |
| La solicitud no vence sola; si nadie acepta queda «Esperando operador» y el cliente la relanza o la cancela | Un trato puede tardar semanas; el cliente decide cuándo cancelar; ADR 0023 |
| La urgencia la declara el cliente con una fecha límite y no lleva recargo; la app solo sugiere marcarla y no la deriva de la fecha | Una fecha cercana no es una ventana agronómica que se pierde; el servidor decide el reparto (oleadas más cortas) y el precio lo negocian las partes; ADR 0023 |
| Sin push por ahora: los avisos se ven dentro de la app (campana y lista) | El push (Firebase o Supabase) se implementa después; el modelo de oleadas no cambia; ADR 0023 |
| Sin zonas, sin distancia y sin precio de referencia | El mercado es abierto; los precios los ponen el cliente y el proveedor |
| El único filtro geográfico es el departamento, y solo el cliente amplía una solicitud a otros departamentos | Una solicitud llega a los operadores que trabajan en su departamento; si ninguno convence, el cliente decide «Buscar también en otros departamentos»; el operador no necesita estar allí y el viaje se negocia; ADR 0023 |
| El operador ve lotes y fotos antes de ofertar, y el contacto solo tras adjudicar | Decide su precio con información sin exponer al cliente |
| La calificación la escribe el cliente en un registro propio; el proveedor solo la ve; el admin modera | Un solo rol escritor por registro |
| Sin cobro ni comisión calculada en la app | Reduce superficie y riesgo; el modelo de ingresos es del negocio |
| La app no comparte la ubicación del operador | Privacidad: la posición se usa solo en el dispositivo para centrar el mapa |
| El cliente y el proveedor se registran solos, se verifican (selfie con cámara y documento) y el admin aprueba cada cuenta | Se entra y se ve la app sin frenar el alta, pero no se negocia con terrenos, dinero y drones ajenos sin saber que la persona existe |
| Una cuenta por app y una persona con a lo sumo una cuenta de cada tipo | Son dos apps; evita cuentas repetidas de la misma persona y que la persona se contrate a sí misma sin verlo |
| El auxiliar no es usuario de la app (ADR 0021) | No hay trabajo propio que justifique una app ni un selector de rol |
| Todos los mapas de las dos apps usan Google Maps y solo llevan el marcador de la propiedad, sin lotes ni polígonos; sin clave en el build se muestra la tarjeta «Mapa no disponible» (ADR 0032, ADR 0033) | Cartografía mantenida y apta para publicar; la clave vive fuera de git; dibujar lotes confunde y el cliente solo marca dónde está la propiedad |
