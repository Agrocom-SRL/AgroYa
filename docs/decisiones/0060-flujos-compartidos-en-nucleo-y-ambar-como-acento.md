# ADR 0060 — Los flujos compartidos viven una sola vez en `nucleo` y el ámbar es el acento

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-21 · **Decide:** el dueño · **Enmienda:** ADR 0033, puntos 3 («las pantallas viven en cada app») y 5 («la app cliente tiene su propia pantalla de verificación»), y ADR 0029 en lo que toca a la paleta · **Contraparte:** ADR 0099 de `agroya-web`, principio A.4 («los flujos compartidos son iguales en las dos apps y viven en `nucleo`: registro con aceptación previa, estado de la cuenta, verificación y eliminación») y capítulo C (una sola pantalla de avisos) · **Precisa:** ADR 0047 (acceso unificado), ADR 0058 (cuenta en revisión).

## Contexto

El ADR 0033 separó el código en `lib/cliente/`, `lib/operador/` y `lib/nucleo/`, y la prueba de arquitectura vigila que las apps no se importen entre sí. Pero no impide que cada app escriba por su cuenta lo mismo que la otra. Como las dos apps resuelven igual el acceso, el registro, el estado de la cuenta, la verificación, «Mis datos», los avisos y el chat, cada una armó su propia versión, con otro estado, otra llamada a la API y otro aspecto. Cada arreglo se hace dos veces y las apps se separan un poco más en cada PR. El dueño lo ve en tres cosas:

1. **Pantallas iguales construidas dos veces.** Acceso, estado de la cuenta, registro, verificación, eliminación y preferencias de avisos no son simétricas ni en lo visual ni en el código.
2. **Verde plano.** Casi todo es verde. El único cálido de la interfaz, el ámbar `#F5A524` del botón principal, aparece en muy pocos lugares, y no hay ningún otro color que haga de acento.
3. **Falta una arquitectura compartida.** La regla del ADR 0099 de `agroya-web` (principio A.4) todavía no se cumple en el código.

El ADR 0047 ya unificó la portada (`PortadaAccesoPantalla`, que recibe de cada app un `ContenidoPortadaAcceso`), y `nucleo` ya tiene completos la eliminación de la cuenta, la calificación (`CalificarPagina`) y la página de «Mis datos». Ese es el patrón que se quiere: una pantalla en `nucleo` y un contenido por app. El resto no lo sigue.

### Diagnóstico (inventario sobre `origin/develop`, `ebc8b5a5`)

**Clases con el mismo nombre definidas en las dos apps** (17). Cada una es una copia: `ChatCubit`, `ChatEstado`, `ChatPantalla`, `MensajeChat`, `PaginaMensajes`, `PaginaSolicitudes`, `SolicitudDetallePantalla`, `DatosRegistroConCelular`, `RegistroConCelularResultado`, `RegistroConCelularFalla` y sus siete subclases (`RegistroTokenInvalido`, `RegistroCuentaYaRegistrada`, `RegistroVersionLegalDesactualizada`, `RegistroDemasiadosIntentos`, `RegistroNoDisponible`, `RegistroSinConexion`, `RegistroDesconocido`). Además hay dos `EstadoCuentaCubit`, uno en `nucleo` y otro en `operador`.

| Flujo | Cliente | Operador | Qué difiere |
|---|---|---|---|
| Marco del acceso | `cliente/acceso/presentation/lienzo_acceso.dart` (`LienzoAcceso`) | `operador/acceso/presentation/lienzo_acceso_operador.dart` (`LienzoAccesoOperador`) | Son copias línea por línea: solo cambia `RolApp.cliente` por `RolApp.operador`, y el estilo de importación (relativo en una, `package:` en la otra). |
| Dominio del registro | `cliente/acceso/domain/acceso_repositorio.dart` (`AccesoRepositorio`, `SesionCliente`) | `operador/acceso/domain/acceso_proveedor.dart` (`AccesoProveedorRepositorio`, `SesionProveedor`) | Tienen la misma interfaz (`sesionActual`, `registrarConCelular`, `entrarConCelular`, `cerrarSesion`) y la misma jerarquía de fallas, copiada. Cambian la ruta (`/api/clientes/registro-por-celular` o `/api/proveedores/registro-por-celular`) y el tipo de sesión. El cliente tiene demo (`acceso_demo.dart`) y el operador no. |
| Registro (pantalla y estado) | `registro_celular_pantalla.dart` (622 líneas), `registro_celular_cubit.dart` (448), `registro_celular_estado.dart` | `registro_proveedor_pantalla.dart` (1022), `registro_cubit.dart` (291), `acceso_cubit.dart` (241), `entrada_celular_pantalla.dart`, `verificacion_celular_paso.dart` | Las dos usan las vistas de `nucleo/auth/cuenta` (`PasoNombreVista`, `PasoCelularVista`, `CodigoCelularVista`, `BloqueLegalRegistro`), pero cada una arma sus propios pasos, progreso, cabecera, panel de falla y orden. La aceptación legal va en el paso 1 del cliente y en el paso 3 del operador (lo señala el ADR 0099). El cliente usa `AvisoMarketplace`/`TarjetaPasoAcceso`; el operador, `IndicadorPasosCampo`/`BarraAccionesCampo`/`CapaEnviandoCampo`. |
| Puerta de acceso y arranque | `puerta_acceso_cliente.dart` (307) + `arranque_cubit.dart`, `splash_pantalla.dart`, `onboarding_pantalla.dart` (609), `retomar_registro_pantalla.dart` | `acceso_pantallas.dart` (`PuertaAcceso`, 135) + `AccesoCubit` | Las dos resuelven lo mismo: sesión, cuenta en eliminación, compuerta legal y sin señal. Lo hacen con cubits y pantallas de error distintos. Solo el cliente tiene onboarding y la pantalla «retomar registro». |
| Estado de la cuenta | `cliente/verificacion/presentation/tarjeta_estado_cuenta.dart` (`TarjetaEstadoCuenta`, `EstadoCuentaClientePerfil`), que lee `GET /api/verificacion` | `operador/cuenta/presentation/estado_cuenta_pantalla.dart` (`PuertaAprobacion`, `EstadoCuentaPantalla`, 377) + su propio `estado_cuenta_cubit.dart`, que lee `GET /api/proveedores/mi`, y `hoja_cuenta_en_revision.dart` | Hay tres fuentes para un mismo dato. `nucleo/cuenta/estado` tiene otro `EstadoCuentaCubit` (lee `GET /api/cuenta/mis-datos`) que las dos apps registran. El operador tiene una página completa con «Qué falta» y es la raíz mientras la cuenta no está aprobada; el cliente solo tiene una tarjeta en su Perfil. |
| Verificación de identidad | `cliente/verificacion/` (pantalla de 538 líneas, cubit, `POST /api/verificacion`) | `operador/cuenta/presentation/documentos_pantalla.dart` + `documentos_cubit.dart` + `documento_detalle_pantalla.dart` (`/api/proveedores/documentos`), y **otra** `operador/perfil/presentation/documentos_pantalla.dart` de solo lectura (demo) | Desde el ADR 0098 de `agroya-web` las dos apps piden lo mismo (selfie y cédula por los dos lados), pero cada una tiene su pantalla, su cubit y su endpoint. Dentro del operador hay dos `DocumentosPantalla`. |
| Mis datos | `cliente/cuenta/data/mis_datos_red.dart`, `mis_datos_demo.dart`, `MisDatosClienteRepositorio` | `operador/cuenta/data/mis_datos_red.dart`, `mis_datos_demo.dart`, `MisDatosProveedorRepositorio` | La página ya es común (`MisDatosPagina`). Los repositorios son copias que llaman al mismo `GET /api/cuenta/mis-datos`; solo cambian el nombre y el cliente HTTP. |
| Puerta HTTP | `cliente/red/cliente_http.dart` (`ClienteHttp`) | `nucleo/api/marketplace_http.dart` (`MarketplaceHttp`) | Las dos clases hacen lo mismo: decodifican el JSON y traducen la falla a `FallaMarketplace`. El cliente usa las dos: `ClienteHttp` en 15 archivos y `MarketplaceHttp` en 3. |
| Preferencias de avisos | `nucleo/notificaciones/preferencias/preferencias_avisos_pantalla.dart` (`GET/PUT /api/preferencias/avisos`), que se abre desde el menú de configuración común | `operador/negociacion/presentation/avisos_pantalla.dart` (`AvisosCubit`, `AvisosPantalla`, 419) sobre `/api/notificaciones/preferencias` | Hay dos pantallas y dos endpoints. El ADR 0099 (C) deja una sola fuente (`/api/preferencias/avisos`) y retira los booleanos de `/api/notificaciones/preferencias`. El PR #459 (abierto) toca esta zona. |
| Chat | `cliente/chat/` (`ChatCubit` 412, `ChatPantalla` 527, dominio y red propios) | `operador/negociacion/presentation/chat_cubit.dart` (414), `chat_pantalla.dart` (423) | Los dos llaman a `/api/solicitudes/{id}/mensajes`, `/fotos` y `/leidos`. El PR #458 ya llevó a `nucleo` el separador de día y la carga, pero el estado, la paginación, el envío y el reporte siguen duplicados. |
| Alarma a pantalla completa | `cliente/en_vivo/presentation/alarma_oferta_pantalla.dart` (146) + `alertas_cliente_host.dart`/`_cubit.dart` | `operador/negociacion/presentation/alarma_pantalla.dart` (532) + `alertas_en_vivo_host.dart`/`_cubit.dart` | Avisan de cosas distintas (una oferta nueva o una solicitud nueva), pero el armazón es el mismo: imagen, velo, cifras, «Ver» y «Ahora no», sonido y canal en vivo. Cada app lo construye a su manera. |
| Piezas de UI propias de una app | `cliente/comun/presentation/fila_dato.dart` (`FilaDato`, `ListaDatos`, `TituloSeccion`), `cabecera_pagina_cliente.dart` | — | Repiten `FilaDatoCampo` y `CabeceraVerdeCampo` de `nucleo/ui/componentes`. |
| Dos catálogos | `nucleo/marketplace/ui/` (38 archivos, `*Marketplace`) | `nucleo/ui/componentes/` (98 archivos, `*Campo`) | Siguen conviviendo, aunque el ADR 0033 (punto 3) pide uno solo. Por ejemplo, hay dos botones principales: `BotonPrincipalMarketplace` (23 archivos) y `BotonPrimarioCampo` (50). |

**Ya compartidos (el patrón a seguir):** portada (`PortadaAccesoPantalla`), eliminar la cuenta (`EliminarCuentaPantalla`, `CuentaEnEliminacionPantalla`), calificar (`CalificarPagina`; en cada app queda un envoltorio de 60 líneas), «Mis datos» (`MisDatosPagina`), editar datos personales, bandeja de avisos, soporte, reclamos y reaceptación legal.

**Estilo de código asimétrico.** El cliente importa con rutas relativas (883 importaciones relativas y 166 con `package:`) y el operador con `package:agroya/` (17 relativas y 831 con `package:`). Al comparar dos archivos equivalentes, esas diferencias tapan las que importan.

**Color.** Fuera de `nucleo/ui` no hay ningún `Color(0x…)`: lo impide `test/nucleo/ui/tokens_sin_sueltos_test.dart`. Lo que sí hay son pantallas que leen colores crudos de `ColoresCampo` y se saltan los roles de `PaletaCampo`: `nucleo/marketplace/ui/configuracion_mapa.dart` (2), `operador/negociacion/presentation/mapa_solicitudes_google.dart`, `nucleo/auth/presentation/portada_acceso_pantalla.dart`, `cliente/propiedades/presentation/mapa_punto_central_campo.dart` y `cliente/acceso/presentation/onboarding_pantalla.dart`.

**El acento falta.** `ColoresCampo.naranjaMarca` (`#FF6A00`) está definido y documentado como el color del marcador de la propiedad (`docs/diseno/componentes.md`, `especificacion-pantallas.md`), pero **ningún archivo lo usa**: el marcador se pinta con `paleta.ambar`. El único cálido de la interfaz es el ámbar `#F5A524`, y `DESIGN.md` lo reserva para la acción principal y unos pocos contadores, menos del 10 % de la pantalla. Lo demás es verde (`cabecera`, `acento`, `navegacionActiva`, `acentoContenedor`, chips, bordes de selección, progreso). La regla 60/30/10 de `DESIGN.md` deja el 10 % para «verde para acciones y ámbar para alertas», así que no hay un acento que marque dónde está la persona (el paso en curso, la pestaña activa) ni lo que le falta hacer.

## Decisión

### 1. Qué vive en `nucleo` y qué queda en cada app

**En `nucleo` (una sola vez, con su estado, su dominio y su red):**

| Flujo compartido | Carpeta destino | Qué aporta cada app |
|---|---|---|
| Arranque y puerta de acceso (sesión, cuenta en eliminación, compuerta legal y de versión, sin señal) | `nucleo/auth/acceso/` | El destino al entrar (el inicio de su app) y su `ConfiguracionDeApp` |
| Registro con aceptación previa: nombre, correo y código, celular de contacto, mayoría de edad y aceptación legal **antes** de pedir datos (ADR 0099 A.4) | `nucleo/auth/registro/` | La ruta de registro, el tipo de sesión y, en el operador, los pasos extra (dron y fotos) como pasos inyectados |
| Onboarding (las páginas de bienvenida antes del acceso) y «Retomar registro» (volver a un registro a medias) | `nucleo/auth/onboarding/` y `nucleo/auth/registro/` | El contenido de las páginas del onboarding (textos e imágenes de su app) y los pasos de su registro. Las dos apps los tienen (decisión del dueño, 2026-12-21) |
| Ingreso con código | `nucleo/auth/acceso/` | Nada más que su `ConfiguracionDeApp` |
| Estado de la cuenta: **página completa** (pastilla, paso a paso, «Qué falta», motivo, «Volver a enviar a revisión») que es la raíz de la app mientras le falte algo para operar, en las dos apps (decisión del dueño, 2026-12-21; ADR 0058) | `nucleo/cuenta/estado/` | Los requisitos los entrega el servidor (ADR 0099 A.1). La app solo dice a qué pantalla lleva cada requisito y cuál es su inicio al terminar |
| Verificación de identidad (selfie y cédula por los dos lados, captura, envío, borrado de la copia, versiones), **una sola pantalla sobre un solo endpoint** para las dos apps (decisión del dueño, 2026-12-21) | `nucleo/cuenta/verificacion/` | Nada: los documentos y sus tipos los entrega el servidor |
| Mis datos y edición de datos personales | `nucleo/cuenta/mis_datos/`, `nucleo/cuenta/datos/` (ya están) | Nada: se borran los dos repositorios por app |
| Eliminación de la cuenta | `nucleo/auth/cuenta/` (ya está) | Nada |
| Preferencias de avisos (interruptor general y categorías del servidor) | `nucleo/notificaciones/preferencias/` (ya está) | El operador agrega su sección «Solicitudes que quiero recibir» como bloque propio debajo |
| Chat de un servicio | `nucleo/chat/` | Quién es «la otra parte» y la ruta de la solicitud |
| Alarma a pantalla completa (armazón, velo, sonido, «Ver» y «Ahora no») | `nucleo/ui/organismos/` + `nucleo/envivo/` | El contenido: oferta nueva o solicitud nueva |
| Calificar, soporte, reclamos, bandeja de avisos, legal | ya están en `nucleo` | Su envoltorio de contenido |
| Puerta HTTP | `nucleo/api/` (una sola clase; `ClienteHttp` se retira) | Nada |

**Verificación con un solo endpoint.** Hoy el cliente envía su verificación a `/api/verificacion` y el operador a `/api/proveedores/documentos`. El dueño decidió unificarlo: las dos apps usan un solo endpoint de verificación de identidad. Lo define un ADR gemelo en `agroya-web` (backend y contrato), con su PR, que fija la ruta, el formato de los documentos pedidos y su estado, y qué pasa con los documentos del proveedor que no son de identidad si el servidor vuelve a pedirlos. Hasta que ese contrato esté en `openapi.yaml`, la fase de verificación de este refactor (fase 3) no empieza.

**En cada app (lo que solo existe en ella):** el cliente tiene propiedades, cultivos, publicar y editar solicitudes, ofertas y comparador, seguimiento del trabajo, contactos y reportar un problema. El operador tiene el mapa de solicitudes, ofertar y negociar, contratos, drones, disponibilidad, departamentos donde trabaja, calificar al cliente y los documentos propios del proveedor que no son de identidad (si el servidor los pide). Además, cada app conserva su `app/`, su `di/` (raíz de composición) y su `ConfiguracionDeApp`.

### 2. Una pantalla compartida no se copia por app: se parametriza por flavor

- **Un solo punto de variación por app: `ConfiguracionDeApp`.** Es una clase inmutable que se declara en `nucleo` y cuyos valores pone cada app en su `di/`. Lleva `RolApp`, el tipo de cuenta, las rutas propias (registro, sesión), los contenidos (`ContenidoPortadaAcceso` y similares), los pasos extra del registro y los destinos de navegación. La UI la lee con `context.read<ConfiguracionDeApp>()`.
- **Una pantalla de `nucleo` no pregunta por el flavor.** No hay `if (rol == RolApp.operador)` dentro de un flujo compartido: lo que cambia entra por la configuración (contenido, pasos, destinos) o por los tokens de `TemaCampo`. Los 56 dp del operador y los 48 del cliente, y el contraste AAA de su claro, siguen siendo tokens (ADR 0029).
- **Lo que queda en la app es un envoltorio de contenido, no una copia.** Sigue el modelo de `contenidoPortadaCliente` y `contenidoPortadaOperador`: un archivo corto que solo declara datos y callbacks, sin estado ni layout propio.
- **Una sola clase por concepto.** Ningún nombre de clase se define a la vez en `lib/cliente` y en `lib/operador`. Si las dos necesitan `ChatCubit`, se mueve a `nucleo`.
- **Una diferencia de producto entre apps se declara.** Si una app tiene un paso que la otra no tiene (por ejemplo, los pasos del dron), se escribe en este ADR o en uno nuevo y entra por la configuración. No se resuelve con una pantalla aparte.
- **Un solo estilo de importación:** `package:agroya/…`. Se aplica a cada archivo que se mueve o se toca. Al cerrar la fase 8, el lint `always_use_package_imports` lo vuelve obligatorio.

### 3. Paleta: el ámbar es el acento, sin colores sueltos

El dueño decidió (2026-12-21) que el acento es el **ámbar actual `#F5A524`**, el del botón principal, y no el naranja `#FF6A00` del logo. No hay un segundo cálido: el ámbar deja de ser solo «la acción principal y unas alertas» y pasa a ser el acento de toda la interfaz, con reglas medidas.

- **Roles: la familia `ambar` que ya existe, más un rol de texto.** En `PaletaCampo` los nombres `acento`, `sobreAcento`, `acentoContenedor`, `sobreAcentoContenedor` y `acentoTexto` ya son los verdes de selección, foco, enlaces y progreso, y los usan cientos de pantallas. Para no cambiarles el sentido, el acento ámbar usa los roles que ya tiene, con valor en las cuatro paletas (`claroCliente`, `claroOperador`, `oscuro` y el `claro` heredado mientras exista):
  - `ambar`: el relleno o gráfico del acento (`#F5A524` en los claros, `#FFC547` en el oscuro).
  - `sobreAmbar`: el texto o ícono sobre un relleno `ambar` (grafito `#1F2623`, 7,57:1; negro en el oscuro, 13,3:1).
  - `ambarContenedor` y `sobreAmbarContenedor`: el fondo tenue y su texto, para insignias y pastillas.
  - `ambarTexto` (**rol nuevo**): el ámbar oscuro para texto o ícono sobre `fondo` o `superficie`. Nace con el valor de `alerta` de cada paleta y la fase de paleta fija el tono final (ver «Pendiente por decidir»).
- **Contraste medido** (WCAG 2.2, la misma fórmula que `ContrasteWcag`):

  | Par | Contraste | Regla |
  |---|---|---|
  | `ambar` `#F5A524` sobre blanco (`superficie`) | 2,04:1 | No llega a 4,5:1 (texto) ni a 3:1 (gráfico). **El ámbar nunca es texto** sobre fondos claros, y sobre ellos no es el único indicador de un estado: va como relleno con su contenido en `sobreAmbar` y con otra señal (peso, ícono o texto). |
  | `ambar` sobre el fondo de la app `#F3F5F1` | 1,86:1 | Igual que sobre blanco. |
  | `sobreAmbar` `#1F2623` sobre `ambar` | 7,57:1 | AAA: el texto sobre un relleno ámbar va siempre en `sobreAmbar`. |
  | `ambar` sobre la cabecera y la pestaña activa `#0F3D2A` | 5,98:1 | Como gráfico (punto, línea, ícono) pasa 3:1 con margen. Como texto llegaría a AA, pero no a AAA, que el claro del operador exige: sobre verde también va como relleno con `sobreAmbar`. |
  | `ambar` oscuro `#FFC547` sobre el fondo `#0A0D0B` y la cabecera `#24562F` | 12,4:1 y 5,45:1 | En el oscuro sí sirve como gráfico sobre cualquier fondo. |
  | `sobreAmbarContenedor` sobre `ambarContenedor` `#FDF0D3` | 5,24:1 (cliente, `#8A5A00`) y 7,43:1 (operador, `#6B4600`) | AA y AAA: insignias y pastillas. |
  | `ambarTexto` provisional sobre `fondo` | 5,40:1 (cliente, `#8A5A00`), 7,65:1 (operador, `#6B4600`), 12,4:1 (oscuro, `#FFC547`) | Debe llegar a AA en el cliente y a AAA en el claro del operador y en el oscuro. |

- **Dónde se usa el acento**, como máximo un elemento de acento por bloque y nunca más del 10 % de la pantalla (el botón principal ámbar cuenta en ese 10 %):
  1. El **marcador de la propiedad** en todos los mapas: ya es `ambar` con contorno de `superficie`, y así queda. Se corrige la documentación que lo describía en naranja (`componentes.md`, `especificacion-pantallas.md`, `DESIGN.md`).
  2. El **paso en curso** del `IndicadorPasosCampo` (registro, publicar solicitud) y del paso a paso del estado de la cuenta: un círculo `ambar` con el número en `sobreAmbar` y la etiqueta del paso en peso 800. Los pasos hechos siguen en verde.
  3. El **indicador de la pestaña activa** de `BarraInferiorCampo`: un punto o una línea `ambar` sobre la píldora verde de `navegacionActiva` (5,98:1 en los claros, 7,96:1 en el oscuro). La píldora verde se mantiene y sigue siendo la señal principal.
  4. El **distintivo de la app** («Cliente» u «Operador») en `EncabezadoDeMarca` y los íconos de sección sobre las cabeceras verdes: relleno `ambar` con `sobreAmbar`, o ícono `ambar` sin texto.
  5. Las **insignias de «acción requerida»** (un requisito pendiente en «Qué falta», un documento rechazado o por vencer) en `ambarContenedor` con `sobreAmbarContenedor`, siempre con ícono y texto.
- **Dónde no se usa:** texto corrido, fondos grandes, bordes de foco de los campos (siguen verdes, y ámbar en el perfil) y los estados de error, éxito o información, que conservan sus roles semánticos. Un bloque que ya tiene el botón principal no suma otro acento.
- **`ColoresCampo.naranjaMarca` se retira en la fase de paleta.** No lo usa ningún archivo de `lib/`: el marcador ya se pinta con `paleta.ambar`. El naranja `#FF6A00` sigue en los recursos de la marca, que no leen la constante de Dart: el símbolo (`assets/marca/agroya-simbolo.svg`), el fondo del ícono de Android (`ic_launcher_background.xml`) y el splash del cliente (`flutter_native_splash-cliente.yaml`). Si algún día el logo se dibuja en Dart, el naranja vuelve como token de marca, solo para el logo.
- **Ningún color suelto fuera de `nucleo/ui`.** Ya rige para `Color(0x…)`. Se amplía a los colores crudos de `ColoresCampo` y a `Colors.*`, salvo `Colors.transparent`. Una pantalla solo lee roles de `context.paleta`. Los seis usos actuales de `ColoresCampo` fuera de `nucleo/ui` pasan a roles (`ambar` para el marcador, `SobreFotoCampo` para los velos).

### 4. Orden del refactor (una fase = un PR pequeño, que se fusiona solo con la CI en verde)

Cada fase mueve un flujo, borra la copia en el mismo PR, deja el envoltorio de contenido en la app, regenera solo los goldens de ese flujo y achica la lista de deudas de la prueba de arquitectura (punto 5).

| Fase | PR | Contenido |
|---|---|---|
| 0 | Vigilancia | `test/arquitectura/flujos_compartidos_test.dart` y la ampliación de `tokens_sin_sueltos_test.dart`, con la **lista de deudas actual** congelada: pasan hoy y fallan si aparece una deuda nueva. `ConfiguracionDeApp` vacía, registrada en las dos raíces. |
| 1a | Acceso: marco y dominio | Un solo `LienzoAcceso(rol)` en `nucleo/auth/presentation/`, y se borra `LienzoAccesoOperador`. El dominio del registro (`DatosRegistroConCelular`, `RegistroConCelularResultado`, `RegistroConCelularFalla` y sus subclases) pasa a `nucleo/auth/registro/domain/`, y se borran las dos copias. |
| 1b | Acceso: repositorio y puerta | Un `AccesoRepositorio` común, con red y demo, parametrizado por la ruta de registro y el mapeo de sesión. Una `PuertaAcceso` común (sesión, eliminación, compuerta legal y de versión, sin señal) con un `ArranqueCubit` único. Se retiran `AccesoProveedorRepositorio`, `PuertaAccesoCliente` y la `PuertaAcceso` del operador. El onboarding (`onboarding_pantalla.dart` del cliente) pasa a `nucleo/auth/onboarding/` con el contenido de cada app, y el operador lo estrena. |
| 1c | Registro | Un `RegistroCubit` y una `RegistroPantalla` comunes, con aceptación previa en el primer paso de las dos apps. Los pasos del dron y las fotos del operador entran como pasos inyectados por `ConfiguracionDeApp`. «Retomar registro» (`retomar_registro_pantalla.dart` del cliente) pasa a `nucleo/auth/registro/` y el operador lo estrena. Se borran `registro_celular_*`, `registro_proveedor_pantalla.dart`, `registro_cubit.dart`, `entrada_celular_pantalla.dart` y `verificacion_celular_paso.dart`. |
| 2 | Estado de la cuenta | Una fuente (`EstadoCuentaCubit` de `nucleo`, sobre `GET /api/cuenta/mis-datos` o el endpoint que fije el contrato), una `EstadoCuentaPantalla` de página completa y una `PuertaAprobacion` en `nucleo/cuenta/estado/`, con «Qué falta» según los requisitos del servidor. En las dos apps la página es la raíz mientras falte algo para operar (el cliente deja de tener solo la tarjeta del Perfil). Se borran el `EstadoCuentaCubit` del operador, `TarjetaEstadoCuenta`/`EstadoCuentaClientePerfil` y `hoja_cuenta_en_revision.dart`, que pasa a `nucleo`. |
| 3 | Verificación de identidad | Una `VerificacionPantalla` en `nucleo/cuenta/verificacion/` (captura y envío ya comunes) sobre el endpoint único. Se borran `cliente/verificacion/presentation/verificacion_pantalla.dart`, el flujo de identidad de `operador/cuenta/documentos_*` y la `DocumentosPantalla` de demo de `operador/perfil/`. **Espera** a que el ADR y el PR gemelos de `agroya-web` dejen el endpoint único en `openapi.yaml`; mientras tanto avanzan las demás fases. |
| 4 | Mis datos y HTTP | Un solo `MisDatosRepositorio` (red y demo) en `nucleo/cuenta/mis_datos/`. `ClienteHttp` se funde en la puerta de `nucleo/api/`, que pasa a llamarse `ApiHttp`. |
| 5 | Preferencias de avisos | Se borra `AvisosPantalla`/`AvisosCubit` del operador. El operador usa `PreferenciasAvisosPantalla` más su bloque «Solicitudes que quiero recibir» (`SeccionPreferenciasDelRol`, debajo de las categorías). Se hace **después** de fusionar el PR #459, que toca la misma pantalla. **Hecha** en el PR #468, gemelo del punto 5 del ADR 0099 de `agroya-web` (#643): sin los booleanos de categoría en `/api/notificaciones/preferencias` y con el tema guardado en `/api/preferencias/app`. |
| 6 | Paleta | Se agrega `ambarTexto` con la prueba de contraste, se aplica el ámbar en los cinco usos del punto 3, se retira `ColoresCampo.naranjaMarca` y se quitan los `ColoresCampo` fuera de `nucleo/ui`. Se actualizan los goldens de las pantallas afectadas, y el dueño confirma el tono de `ambarTexto` con las capturas. No depende de otra fase: puede ir en paralelo a las fases 1 a 5. |
| 7 | Chat | `ChatCubit`, `ChatEstado`, `ChatPantalla` y el dominio del chat pasan a `nucleo/chat/`. |
| 8 | Catálogo y alarma | Un solo botón principal (`BotonPrimarioCampo`): se retira `BotonPrincipalMarketplace`. `FilaDato` y `CabeceraPaginaCliente` pasan a los componentes de `nucleo`. Se crea el organismo de alarma a pantalla completa. Se activa `always_use_package_imports`. **En curso:** el armazón de la ruta de la alarma (vibración y «volver» = «Ahora no») ya es uno solo, `RutaAlarmaCampo` en `nucleo/ui/organismos/`, y cada app solo pone su contenido. |

Las fases 1a a 2 son la prioridad, y la 6 puede ir en paralelo. La 3 entra en cuanto el contrato de `agroya-web` tenga el endpoint único de verificación. Las demás se pueden reordenar.

### 5. Cómo se vigila

- **`test/arquitectura/flujos_compartidos_test.dart` (nuevo):**
  1. *Sin clases gemelas:* ningún nombre de clase pública o privada de nivel superior se declara a la vez en `lib/cliente` y en `lib/operador`.
  2. *Sin pantallas de flujos compartidos en las apps:* en `lib/cliente/**` y `lib/operador/**` no puede haber archivos ni clases `*Pantalla`, `*Cubit` o `*Repositorio` cuyo nombre corresponda a un flujo compartido (`lienzo_acceso*`, `puerta_acceso*`, `registro*_pantalla`, `registro*_cubit`, `estado_cuenta*`, `verificacion*_pantalla`, `documentos_pantalla` de identidad, `mis_datos_red`, `mis_datos_demo`, `avisos_pantalla`, `chat_pantalla`, `chat_cubit`). Lo que queda en la app con esos nombres solo puede ser un envoltorio que importa la pantalla de `nucleo` y no declara un `State`, un `Cubit` ni un `build` de más de N líneas.
  3. *Una sola puerta HTTP:* fuera de `nucleo/api` ninguna clase envuelve `ApiClient`.
  4. Cada regla parte con su **lista de deudas** (las rutas del inventario de este ADR). La lista solo puede achicarse: la prueba falla si aparece una entrada nueva, y también si una entrada de la lista ya no existe, para que se borre de ella.
- **`test/nucleo/ui/tokens_sin_sueltos_test.dart` (ampliado):** además de `Color(0x…)` y los radios literales, falla ante `ColoresCampo.` y `Colors.` (salvo `Colors.transparent`) fuera de `lib/nucleo/ui/`.
- **`test/nucleo/ui/paleta_campo_test.dart` (ampliado):** `sobreAmbar` sobre `ambar` y `sobreAmbarContenedor` sobre `ambarContenedor` llegan a AA en todas las paletas (AAA en el claro del operador y en el oscuro). `ambarTexto` llega a AA en el cliente y a AAA en el claro del operador y en el oscuro. `ambar` sobre `navegacionActiva` llega a 3:1 (gráfico).
- **Revisión:** un PR que agrega una pantalla en `lib/cliente` o `lib/operador` dice en su descripción por qué no es un flujo compartido.

## Alternativas descartadas

- **Mantener las copias y alinearlas a mano en cada PR.** Es lo que se hizo desde el ADR 0047, y las copias se volvieron a separar: el registro sigue teniendo el paso legal en otro lugar, y el chat y el estado de la cuenta siguen duplicados.
- **Un paquete Dart aparte (`packages/agroya_nucleo`) para lo compartido.** Agrega versionado y publicación sin resolver la duplicación: la regla tendría que vigilarse igual. Se puede revisar si el repo crece.
- **Parametrizar con `if (flavor)` dentro de las pantallas.** Esconde la diferencia en el medio del layout y hace que cada cambio toque las dos apps sin que se note. La configuración explícita (`ConfiguracionDeApp`) deja escrita la diferencia.
- **El naranja del logo `#FF6A00` como acento aparte del ámbar.** Era la propuesta inicial de este ADR (roles `marca*`). El dueño eligió el ámbar: queda un solo cálido en la interfaz, el mismo del botón principal.
- **Reemplazar el verde por un cálido como color principal.** Rompe la identidad verde vigente (ADR 0029, `DESIGN.md`) y el contraste: ni el ámbar ni el naranja sirven como texto sobre blanco. Lo que se pide es un acento.
- **Un refactor en un solo PR.** Mezclaría la mudanza mecánica con decisiones de producto, y los goldens de casi todas las pantallas cambiarían a la vez sin revisión posible.

## Consecuencias

- Un cambio en el acceso, el registro, el estado de la cuenta, la verificación, «Mis datos», los avisos o el chat se hace una vez y llega a las dos apps.
- `lib/cliente` y `lib/operador` quedan con lo exclusivo de cada app y sus envoltorios de contenido, y se borran unas 4 000 líneas duplicadas (estimación a partir de los tamaños del inventario).
- Desaparecen dos fuentes del estado de la cuenta (`/api/verificacion` como estado y `/api/proveedores/mi` como estado) y un endpoint de preferencias. La fase 3 necesita un ADR y un PR gemelos en `agroya-web` que definan el endpoint único de verificación; la 5 puede necesitar otro (ADR 0099 A.5).
- El cliente gana la página completa del estado de la cuenta como raíz mientras le falte algo, y el operador gana el onboarding y «Retomar registro».
- El ámbar deja de ser solo el botón principal: marca dónde está la persona y lo que le falta hacer, con roles medidos, y la prueba de tokens impide que vuelvan los colores sueltos. El naranja `#FF6A00` queda solo en los recursos del logo.
- Al aceptarse este ADR se actualizan en el mismo PR `CLAUDE.md` (estructura por app, la línea «la app `cliente` tiene su propia pantalla de verificación» y la política de UI), el ADR 0033 (nota de enmienda en los puntos 3 y 5), `DESIGN.md` y `docs/diseno/sistema-visual.md` (el ámbar como acento y sus reglas). Se hicieron en el mismo PR que lo aceptó.

## Pendiente por decidir

1. **El tono final de `ambarTexto`** en las tres paletas. Nace con el valor de `alerta` (`#8A5A00` en el cliente, `#6B4600` en el claro del operador, `#FFC547` en el oscuro), que ya cumple los mínimos. La fase 6 lo mide con `ContrasteWcag` y el dueño confirma el tono con las capturas.

Decidido por el dueño el 2026-12-21 (antes pendiente): el acento es el ámbar actual y no el naranja del logo; el cliente tiene la página completa del estado de la cuenta como raíz; la verificación de identidad se unifica en un solo endpoint con un ADR gemelo en `agroya-web`; el onboarding y «Retomar registro» están en las dos apps.
