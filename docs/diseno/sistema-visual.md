# Sistema visual de DronAgro

DronAgro (titular: Agrocom) es un marketplace de fumigación con drones: el cliente solicita un servicio, los proveedores (pilotos y dueños de drones) ofertan y lo ejecutan. La interfaz móvil es la fortaleza del producto y se publica en Android, iOS y iPad con dos flavors: `cliente` (online-first) y `piloto` (offline en el lote).

Este documento fija el lenguaje visual común. El código vive en `lib/nucleo/ui/`; la vitrina (`lib/nucleo/ui/vitrina_campo/`, pestaña **Sistema**) lo muestra corriendo; las capturas están en `docs/diseno/capturas/`. Las decisiones de librerías están en `docs/decisiones/0009-sistema-visual-y-librerias-ui.md`.

## 1. Principios

1. **Una acción principal por pantalla.** El botón verde ocupa el ancho completo y es el elemento de mayor peso. Todo lo demás es secundario.
2. **Sin sobrecarga.** Un dato protagonista, un apoyo, una acción. Cada elemento adicional debe justificar el espacio que ocupa.
3. **El contraste es una función, no un gusto.** Cada par de color tiene un ratio medido y un test que lo vigila.
4. **El lote no tiene señal; la interfaz tampoco espera.** En piloto la pantalla cambia antes de que exista respuesta (datos desde `drift`, sin esqueletos). Solo el flavor cliente muestra esqueletos de carga.
5. **Movimiento con propósito.** Se anima lo que explica un cambio de estado; no se anima lo que se repite cien veces al día.
6. **Una sola voz visual.** Los dos flavors comparten tokens, componentes y modo por defecto (los dos arrancan en claro). El flavor cambia su propia paleta de claro y el tamaño táctil, no el lenguaje.

## 2. Modos y paleta

Paleta Industrial AgTech: verde agrícola `#347A36` para la acción, grafito `#29343A` para la estructura y ámbar `#F5A623` solo para lo que pide atención (regla 60 / 30 / 10). El código lleva los valores a `PaletaCampo` y `ColoresCampo`; `docs/diseno/tokens/tokens.json` conserva el handoff original (los bloques `dark` y `campo` por separado), hoy fusionados en un solo oscuro. Dos modos (`ModoVisualCampo`): **claro** (predeterminado en los dos flavors) y **oscuro** (alto contraste AAA sobre un fondo casi negro y neutro, no negro puro, para que los verdes se distingan del fondo; para sol directo y guantes; fusiona lo que el handoff separaba en «Oscuro» y «Campo AAA», ADR 0008). El modo se elige y persiste en Ajustes; ningún flavor sigue el modo del sistema. Cada pantalla lee roles de `PaletaCampo` (`context.paleta.texto`), nunca valores hexadecimales.

**Claro del cliente.** El flavor `cliente` tiene su propio claro (`PaletaCampo.claroCliente`, handoff «DronAgro Cliente»): verde profundo `#0F3D2A` para identidad (cabeceras, pestaña activa, contadores), verde bosque `#1B6B43` para selección, foco, enlaces y progreso, verde tenue `#E1EDE3` para chips y pastillas, texto grafito `#1F2623` y secundario `#5E6A64`, y ámbar `#F5A524` solo en la acción principal y el contador de notificaciones. El flavor se elige al construir el tema (`AgrocomThemeCampo.construir(modo:, flavor:)`, `TemaVisualApp(flavor:)`), que instala además las medidas de componentes de cada app (`TemaCampo`); el oscuro es común a los dos flavors.

**Claro del piloto (ADR 0029).** El flavor `piloto` tiene su propio claro (`PaletaCampo.claroPiloto`): la misma familia que el claro del cliente — mismo `fondo`, `superficie` y ámbar solo en la acción principal — oscurecida donde hace falta para que todo texto llegue a AAA (7:1), porque el piloto trabaja siempre a pleno sol y con guantes, también en su claro. Cambian `textoSecundario` (`#47504C`), el acento (`#155535`, acento/acentoTexto/éxito/apoyo) y los tres semánticos de texto (`alerta` `#6B4600`, `error` `#902323`, `info` `#135379`); `texto` (`#1F2623`) ya era AAA y no cambia. El oscuro no cambia.

Ratios medidos con la fórmula WCAG 2.x de luminancia relativa (`ContrasteWcag`, vigilados en `test/nucleo/ui/paleta_campo_test.dart`).

### Roles

| Rol | Claro | Oscuro | Uso |
|---|---|---|---|
| `fondo` | `#F3F5F1` | `#0A0D0B` | Fondo de pantalla |
| `superficie` | `#FFFFFF` | `#141917` | Tarjetas, hojas |
| `superficieElevada` | `#FFFFFF` | `#1A201D` | Modal, oferta entrante, menú |
| `superficie2` | `#E9EEE7` | `#1C2320` | Chips, filtros inactivos, bloques internos |
| `texto` | `#202A2E` | `#FFFFFF` | Texto principal (AAA) |
| `textoSecundario` | `#5F6C65` | `#D7E2D9` | Apoyo (AA en las tres superficies del claro; AAA en las del oscuro) |
| `acento` | `#347A36` | `#8EE08F` | Relleno de la acción principal |
| `sobreAcento` | `#FFFFFF` | `#000000` | Texto sobre el acento |
| `acentoTexto` / `exito` | `#347A36` | `#8EE08F` | Acento y éxito como texto o ícono |
| `grafito` / `sobreGrafito` | `#29343A` / `#FFFFFF` | `#1C2320` / `#FFFFFF` | Cabecera de ticket, filtro activo, FAB secundario |
| `ambar` / `sobreAmbar` | `#F5A623` / `#29343A` | `#FFC547` / `#000000` | Relleno de atención (banner sin señal, turno); no es color de texto |
| `alerta` | `#7A4B00` | `#FFC547` | Advertencia como texto o ícono |
| `error` | `#A12727` | `#FF9494` | Error como texto o ícono |
| `info` | `#14577F` | `#8CCBF2` | Información como texto o ícono |
| `rellenoError`, `rellenoInfo` | `#DC4545`, `#2785C7` | `#FF9494`, `#8CCBF2` | Relleno vivo (pin, botón destructivo); no es color de texto |
| `borde` | `#DDE4DC` | `#2E3833` | Divisor decorativo |
| `bordeFuerte` | `#7A877D` | `#6B8272` | Borde de campos y controles (3:1) |
| `apoyo` | `#4C8C3A` | `#8EE08F` | Íconos, marcadores y gráficos; nunca texto |

Cada acento tiene su par tonal para chips y avisos (`acentoContenedor`, `ambarContenedor`, `infoContenedor`, `errorContenedor`, cada uno con su `sobre*Contenedor`); `PaletaCampo.contenedorDe(rol)` devuelve el par de un rol. El post-it de oferta usa `papel`, `papel2`, `papelDoblez` y `sobrePapel`.

Medidas que sostienen la tabla:

- `texto` sobre `fondo` claro: 13,37:1; `textoSecundario` claro: 5,01:1 sobre `fondo`, 5,50:1 sobre `superficie` y 4,67:1 sobre `superficie2`. El valor del handoff `#68756D` medía 4,40:1 sobre `#F3F5F1`; se oscureció a `#5F6C65` y no se limita a superficies blancas.
- En claro, el verde de acento mide 4,81:1 sobre `fondo` y 5,27:1 sobre `superficie`; el texto blanco sobre el acento, 5,27:1.
- Los colores de texto semánticos de claro son las variantes oscuras del handoff (`onErrorContainer`, `onInfoContainer`, `onAmberContainer`): 6,75:1 o más sobre `fondo`. Los tonos vivos del handoff miden menos de 4,5:1 como texto y solo se usan como relleno.
- En oscuro, el acento es el mismo tono como relleno y como texto (`#8EE08F`): 10,08:1 o más incluso sobre `superficie2`, y el texto sobre el relleno (`sobreAcento`, negro) llega a 13,21:1.
- El fondo del oscuro es casi negro y neutro (`#0A0D0B`, no negro puro) y las superficies suben de claridad en gris verdoso apenas teñido (`#141917`, `#1A201D`, `#1C2320`): así la cabecera `#24562F` (2,3:1 contra el fondo), el acento y los contenedores verdes se distinguen del fondo en vez de fundirse en una sola paleta verde.
- En oscuro todo texto, acento y color semántico cumple AAA (7:1) sobre fondo, superficie, superficie elevada y `superficie2`: es el mismo nivel de contraste que el handoff original pedía para su modo campo, ahora el único oscuro que existe.
- El claro del piloto (ADR 0029) cumple AAA en todo texto sobre `fondo`, `superficie`, `superficieElevada` y `superficie2`: `textoSecundario` 7,60/8,33/—/7,08:1, acento 8,03/8,81/—/7,49:1, `alerta` 7,65/8,40/—/7,14:1, `error` 7,81/8,57/—/7,28:1, `info` 7,53/8,26/—/7,02:1 (lo vigila `test/nucleo/ui/paleta_campo_test.dart`). `ambar` queda fuera de esta exigencia: es un relleno (CTA, banner), nunca texto — su par de texto es `sobreAmbar`, que ya llega a 7,57:1.

La elevación en oscuro se expresa subiendo la claridad de la superficie. Los colores que no son de la paleta (sombra de marcadores, atribución y fondo del mapa sin teselas, visor de fotos) son tokens de `ColoresCampo`; una pantalla no declara colores propios (lo vigila `test/nucleo/ui/tokens_sin_sueltos_test.dart`).

### Reglas de color

- El verde agrícola es el único acento de marca; el verde pasto (`apoyo`) acompaña en íconos, marcadores y gráficos, nunca como texto. Un color semántico nunca es el único portador del estado: lleva ícono o texto.
- La acción principal es el botón ámbar con texto grafito, uno por pantalla. Fuera de él, el ámbar es el 10 % que resalta: la marca de lo elegido (`MarcaElegidaCampo`, la casilla de `OpcionGrandeCampo`), los contadores, lo urgente y lo pendiente. Siempre como relleno con su `sobreAmbar` o como `ambarContenedor` con `sobreAmbarContenedor`; nunca texto ámbar sobre blanco.
- El texto sobre un acento usa su `sobre*` a opacidad completa; no se apaga con alpha.
- Sin fondos completamente verdes, neón ni degradados decorativos. En mapas: verde para lote abierto o sano, ámbar para lo que requiere atención.
- Un color nuevo no entra al sistema sin ratio medido y test.

## 3. Tipografía

Dos familias empaquetadas (SIL OFL 1.1, ver `assets/fonts/FUENTES.md`): **Manrope** para texto humano y **JetBrains Mono** para toda cifra (hectáreas, Bs/ha, totales, rondas, calificación) y para el dato técnico. Sin dependencia de red para fuentes: en el lote no hay conexión. Los estilos viven en `TipografiaCampo`.

| Rol Material | Estilo del dominio | Tamaño / peso |
|---|---|---|
| `displaySmall` | `tituloHero` | 38 / 800 |
| `headlineMedium` | `tituloPantalla` (h1) | 28 / 800, interlineado 1,1, −0,02 em |
| `headlineSmall` | `valorDestacado` (h2) | 24 / 800, −0,02 em |
| — | `tituloBloque` (h3) | 22 / 800 |
| `titleLarge` | `tituloSeccion` (título de barra) | 17 / 800 |
| `titleMedium` | `tituloTarjeta` | 14 / 700 |
| `bodyLarge` | `cuerpo` | 15 / 500, interlineado 1,5 |
| `bodyMedium` | `cuerpoSecundario` | 14 / 500, interlineado 1,45 |
| `titleSmall` | `etiqueta` | 12 / 700 |
| `labelSmall` | `etiquetaMono` (overline) | mono 11 / 700, +0,08 em, mayúscula |
| — | `cifraDisplay` | mono 56 / 700, −0,04 em |
| — | `cifraGrande`, `cifraMedia`, `cifraUnidad` | mono 26, 20 y 12 / 700 |

Formato numérico: miles con punto (Bs 7.680) y decimal con coma (4,9). El texto respeta el factor de escala del sistema operativo; ninguna pantalla fija alturas que corten texto escalado al 200 %.

## 4. Espaciado y forma

- Escala de 4 px: `xs` 4, `s` 8, `m` 12, `l` 16, `xl` 24, `xxl` 32, `xxxl` 48 (`EspaciadoCampo`).
- Margen lateral: 16 px en teléfono, 24 px en tableta.
- Radios (`RadioCampo`): `xs` 6, `chip` 12, `media` 14, `campo` 16, `tarjetaCompacta` 18, `tarjeta` 24, `pildora` 28 (botones), `hoja` 32 (hoja inferior), `capsula` 999 (insignias). Ninguna pantalla declara un radio propio.
- Objetivo táctil (`ObjetivoTactilCampo`): 48 px mínimo, 56 px de alto de botón en campo y 72 px para los controles propios del modo campo.

## 5. Elevación

Una sola sombra sutil (`ElevacionCampo`): en claro `0 1 2 / 6 %` más `0 4 14 / 7 %`, con los niveles 2 (oferta, menú) y 3 (modal) escalando esa misma sombra; en oscuro, ninguna — el borde de 1 px (`borde`) separa las superficies, como pedía el modo campo del handoff original. Un borde de 1 px acompaña a una tarjeta para que no dependa de la sombra.

## 6. Iconografía

Material Icons redondeados (`Icons.*_rounded` y `_outlined` para el estado inactivo) como base, 24 px por defecto, 28 px en barras de calificación. El estado activo cambia de contorno a relleno. Un ícono solo, sin texto, lleva `tooltip` o `Semantics.label`. El isotipo de la marca se usa únicamente como marca (launcher, encabezado de sesión).

**Íconos dedicados del dominio** (ADR 0028): lo que Material no cubre — la flota de drones Agras (T10 a T50), el tanque de pulverizado, el lote, el cultivo, la batería, el mando RC, la hectárea, el check de equipo y el piloto (persona con mando y dron, distintivo de la app del piloto) — son SVG propios en `assets/iconos/`, con el mismo trazo (2 px, cuadrícula 24×24) y pintados con `IconoAgrocom`, misma API que `Icon` (`semanticLabel`, `color` de `PaletaCampo`, tamaño de `TamanoIconoCampo`). Son siluetas genéricas por categoría, nunca una copia del isotipo real de un fabricante. Vitrina en la pestaña **Íconos**.

## 7. Motion

Tokens en `MovimientoCampo`.

| Token | Duración | Uso |
|---|---|---|
| `toque` | 100 ms | Escala del botón presionado (0,97), ripple |
| `rapida` | 160 ms | Estrella que se llena, cambio de segmento, insignia |
| `media` | 240 ms | Cambio de tamaño, aparición de banner |
| `lenta` | 320 ms | Entrada de pantalla u hoja modal |
| `esqueleto` | 1400 ms | Ciclo del barrido del esqueleto |

Curvas: `entrada` `cubic(0.23, 1, 0.32, 1)` para lo que aparece; `salida` `cubic(0.4, 0, 1, 1)` para lo que se va; `movimiento` `cubic(0.77, 0, 0.175, 1)` para lo que ya está en pantalla y se desplaza.

Reglas:

1. Una interacción de interfaz dura menos de 300 ms. Lo que el usuario dispara cien veces al día (pestañas, aceptar un registro del lote) no se anima o dura 100 ms.
2. Nada aparece desde escala 0: las entradas parten de 0,95 con opacidad.
3. Solo se animan `transform` y `opacity`; no se animan dimensiones de layout en listas largas.
4. **Reducción de movimiento.** Con "Reducir movimiento" (iOS) o "Quitar animaciones" (Android), `MovimientoCampo.duracion(context, d)` devuelve `Duration.zero`: los desplazamientos, escalas y el barrido del esqueleto se detienen. La opacidad y el color pueden seguir cambiando: reducir no es eliminar el feedback.
5. Háptica (`HapticaCampo`): `seleccion` al cambiar una selección o tomar una foto, `confirmacion` al aceptar una oferta o confirmar un cierre o una incidencia, `alerta` en una oferta por vencer y en un error. Nunca es el único canal de feedback.
6. Ningún elemento anima en bucle salvo el esqueleto de carga y el indicador de sincronización activa. Con movimiento reducido los dos quedan quietos.

**Transiciones de página** (`TransicionesCampo`, `lib/nucleo/ui/transiciones_campo.dart`): `.detalle()` para navegación maestro→detalle (la página nueva entra desde la derecha, la actual se atenúa un poco) y `.modal()` para una pantalla completa que se apila (entra desde abajo con un fundido, como el mapa expandido). Ninguna pantalla construye su propia `PageRouteBuilder`; las dos respetan "reducir movimiento" cayendo a un fundido simple.

## 8. Componentes

Catálogo `*Campo` en `lib/nucleo/ui/componentes/` (un solo import: `componentes_campo.dart`).

| Componente | Función |
|---|---|
| `OfertaServicioCampo` | Oferta entrante: cuenta regresiva en anillo, título, mapa del lote opcional, pago, aceptar y rechazar, con los estados «enviando» y «sin conexión». Recibe `restante` y `total` desde el bloc; el monto llega ya formateado (nunca `double`). |
| `ChipEstadoMarketplace` | Estado en una píldora (aprobación, documento, dron): ícono, texto y tono semántico. En `lib/nucleo/marketplace/ui/`. |
| `EstadoErrorMarketplace` | Error de carga con botón de reintento. En `lib/nucleo/marketplace/ui/`. |
| `CalificacionCampo` | Estrellas de 1 a 5; interactiva para el cliente, de solo lectura para el proveedor. Objetivo táctil de 48 px y etiqueta accesible por estrella. |
| `EsqueletoCampo` | Marcador de carga con la forma del contenido; estático con movimiento reducido. Solo en lecturas en línea: flavor cliente y superficie del proveedor (ofertas, perfil, drones). |
| `NavegacionAdaptativaCampo` | Barra inferior en teléfono; riel lateral en iPad y tabletas (extendido en horizontal); contenido acotado a 720 px. |
| `BarraAccionesCampo` | Acciones ancladas al borde inferior de una pantalla del lote: principal abajo, secundaria encima, nota de apoyo opcional. Respeta el área segura. |
| `EstadoSyncCampo` | Pastilla de estado de sincronización con ícono y texto en mono: «En el dispositivo», «Sincronizando», «Sincronizado», «Sin sincronizar». |
| `GrupoStatsCampo` | Fila de `StatChipCampo` que se apila cuando el ancho no alcanza para el texto escalado. |
| `BurbujaNegociacionCampo` | Una ronda de la negociación: cliente a la izquierda, piloto a la derecha, «R# · QUIÉN», Bs/ha, total y barra de rondas con el turno en ámbar. |
| `TicketPedidoCampo` | Ticket con cabecera grafito (número y estado en ámbar), filas clave/valor (`FilaTicketCampo`), separador punteado y total. |
| `PostItOfertaCampo` | Oferta de un piloto como post-it dibujado en código: esquina doblada, giro de 1° (sin giro con movimiento reducido) e insignia «ELEGIDO». |
| `CollageFotosCampo` | Foto grande, foto y bloque ámbar con el dato de avance, con la hora en mono sobre cada foto. |
| `BannerSinSenalCampo` | Franja ámbar superior «Sin señal · …» con ícono. |
| `StepperCampo` | Entero ±1 con la cifra en mono y botones de 56 px (72 px en campo). |
| `HojaInferiorCampo` | Hoja inferior de radio 32 con manija de 36×4; `mostrarHojaInferiorCampo` la abre como modal. El contenido va en un scroll acotado al 90 % del alto: con el texto al 200 % se desplaza, nunca desborda. |
| `CifraCampo` | Cifra de negocio en mono con su unidad. |
| `ListaPaginadaCampo<T>` | Lista con paginación por páginas y `pull-to-refresh`, lista para un bloc: esqueleto de carga inicial, esqueleto al pie al pedir la página siguiente, fin real, error (inicial y de página) con reintentar, vacío y sin red. |
| `EsqueletoTarjetaOfertaCampo`, `EsqueletoFilaListaCampo`, `EsqueletoPerfilCampo`, `EsqueletoMapaCampo` | Variantes de `EsqueletoCampo` recortadas a la forma real del componente que van a reemplazar. |
| `BotonEnvioCampo` | Botón con el ciclo de un envío al servidor: inactivo → enviando → éxito (tilde, con háptica de confirmación) o error (contorno rojo con "reintentar", con háptica de alerta). |
| `MenuAccionesCampo` | Menú de acciones (⋯) para el encabezado — agrupa lo secundario de una pantalla en vez de sumar botones sueltos. |
| `ChipNotaCampo` | Aviso jerarquizado (información, éxito, advertencia, error, solo lectura), en variante chip compacta o banner de ancho completo con acción; cada tipo lleva su propio ícono, nunca solo color. |
| `mostrarSelectorOpcionesCampo` | Abre una hoja inferior con una lista de opciones de elección única (con la tilde en la elegida) en vez de un diálogo con radios. |
| `TarjetaNotificacionCampo` | Notificación de la bandeja dentro de la app: ícono del canal, título, cuerpo (dos líneas), cuándo llegó y punto de "no leída"; comparte estilo con el canal nativo vía `CanalNotificacionCampo`. |
| `IconoAgrocom` | Ícono dedicado del dominio (ver §6); misma API que `Icon`. |
| `MapaExpandibleCampo` (`lib/nucleo/marketplace/ui/`) | Miniatura de `MapaLote` que al tocarla apila una página con el mapa completo, controles de zoom/recentrado de 48 px y cierre; transición con `TransicionesCampo.modal`. |
| Botones, tarjetas, badges, campos, listas, banners | Catálogo base (ADR 0008), modo campo. |

Los botones principales y secundarios del tema (`FilledButton`, `OutlinedButton`) están configurados por modo con el alto táctil correspondiente. `BotonPrimarioCampo` y `BotonSecundarioCampo` tienen 56 px de alto mínimo y crecen con el texto escalado; aceptan un ícono que acompaña a la etiqueta.

## 9. Patrones por pantalla clave

**Solicitar fumigación (cliente).** Cuatro pasos, uno por pantalla: lote, aplicación, cuándo y precio. Barra de progreso de cuatro segmentos arriba y un único botón verde abajo, anclado sobre el teclado. El paso nuevo entra desde el lado hacia el que se avanza (`media`, 240 ms).

- *Terreno.* El mapa ocupa el 40 % superior: cada propiedad guardada es un pin y un toque la elige; la superficie se lee en grande sobre el mapa. Sin doble toque para acercar: el toque responde al instante y el zoom es por pellizco. Debajo, la lista de propiedades (una sola lista, sin pestañas) y el botón flotante «Agregar propiedad», que abre el panel «Marca la ubicación»: un toque en el mapa pone el punto, se le da un nombre y la acción principal de la barra inferior pasa a «Usar esta ubicación». No se dibuja el contorno: la propiedad nueva es un punto y las hectáreas las declara el cliente en el paso siguiente.
- *Aplicación.* Hectáreas editables (propuestas desde el lote o el contorno), cultivo, producto y dosis. Las opciones son pastillas con tilde y borde de acento cuando están elegidas.
- *Cuándo.* Tira horizontal de fechas a partir de mañana y tres franjas horarias. La fecha deseada es opcional. Debajo, el interruptor «Es urgente» pide una fecha límite y un motivo opcional (pastillas: Plaga, Siembra, Cosecha, Clima, Otro) y explica las consecuencias; una fecha a menos de 2 días solo sugiere marcarla, nunca la marca sola. La urgencia no lleva recargo.
- *Precio.* El cliente propone el precio por hectárea; la superficie total es el dato protagonista (`tituloHero`) y debajo van el total estimado y el resumen de lo que se publica. El precio no es una tarifa: los pilotos lo aceptan o contraofertan. La app no cobra: el texto dice que el pago se hace fuera de ella. Un solo botón publica.
- *Estados.* Esqueleto al cargar, vacío que lleva a agregar una propiedad, error con reintento, y sin conexión al enviar: el aviso aparece arriba del resumen, el formulario queda intacto y el botón pasa a «Reintentar envío».
- *iPad horizontal.* Panel dividido: el mapa fijo a la izquierda en los cuatro pasos y el formulario en una columna de 420 px a la derecha (`NavegacionAdaptativaCampo.anchoCompleto`).

**Ofertas recibidas (cliente).** Lista de las ofertas de una solicitud, cada una con el nombre del piloto, su calificación, el precio por hectárea, el dron, el requisito que no cumple si lo hay y el vencimiento. El orden recomendado es del servidor (propios primero, luego calificación) y el cliente lo cambia. Aceptar es la acción principal de la oferta vigente; contraofertar y rechazar son secundarias. Solo se habilita lo que el servidor permite según el autor y el estado de la oferta. Sin ofertas, el estado vacío explica que los pilotos las verán en el mapa y que el cliente recibirá un aviso.

**Mapa de seguimiento (cliente).** Mapa a pantalla completa con una hoja inferior arrastrable (peek 30 %, expandida 70 %): estado del servicio, piloto, calificación y avance. Un punto marca la última ubicación del piloto, sin estela; con movimiento reducido salta a la posición nueva. Ninguna decoración sobre el mapa salvo controles de zoom y recentrado a 48 px.

**Oferta en el mapa (proveedor).** Cada solicitud abierta es un marcador con el precio por hectárea escrito; el detalle muestra ubicación (departamento, provincia, municipio, comunidad), hectáreas, cultivo, producto, fecha y los requisitos del cliente. Jerarquía: precio propuesto como título; aceptarlo o contraofertar abajo (56 px, ancho completo). En «Mis ofertas» se ordena por quién tiene el turno. La oferta que ya no está vigente y la solicitud ya adjudicada quedan a la vista con un texto neutro, sin color de error. Ofertar y responder requieren red: si no hay señal, el botón muestra el estado y no se queda a medias.

**Línea de tiempo del servicio (cliente).** Seis puntos en vertical: publicada, ofertas, piloto elegido, fumigación, precio final y calificación. Solo el punto en curso lleva su explicación; los demás quedan en una línea. El nodo hecho lleva una tilde, el actual un punto sobre el acento y el pendiente un anillo vacío: el estado no depende solo del color.

**Evidencias y acta (cliente).** Superficie confirmada como dato protagonista, estado del acta con ícono y texto, datos de la aplicación y grilla de evidencias con la leyenda debajo de cada foto. La acción principal es dar la conformidad, con una confirmación en hoja; reportar un problema es la acción secundaria en texto.

**Calificación (cliente).** Hoja inferior de dos toques: una estrella y enviar. Las etiquetas y el comentario aparecen después de elegir la estrella y son opcionales. Al terminar, confirmación inmediata y salida. La escribe solo el cliente; el proveedor la ve en su perfil.

**Perfil de proveedor.** Encabezado con nombre, tipo, calificación promedio y cantidad de servicios; estado de aprobación con chip semántico y lo que significa para operar; aviso si un documento pide atención. Debajo, cuatro métricas operativas (servicios, hectáreas, aceptación y cancelación), hectáreas por mes, documentos con su estado, su disponibilidad y calificaciones recibidas con su distribución. Sin métricas decorativas.

**Mis drones (proveedor).** Una tarjeta por dron: modelo, matrícula, propiedad y tanque; estado con chip; ciclos de batería con barra y los ciclos que quedan. Desde tres cuartos de vida útil la barra pasa a ámbar y el texto pide planificar el recambio. Primero se listan los drones que piden atención.

**Servicio adjudicado (piloto).** El servicio vigente arriba y grande: estado, lote, hectáreas y precio acordado, con la acción principal anclada abajo. Debajo, los próximos y los terminados como filas tocables de al menos 56 px. Lo que se hace en el lote es subir fotos de avance, marcar el progreso y cerrar; todo se lee de `drift` y el registro queda en el dispositivo hasta que hay señal (ADR 0018).


**Incidencia con foto.** Tipo en un selector segmentado, descripción opcional y la foto obligatoria con el hueco en ámbar mientras falte. «Guardar incidencia» anclado abajo, habilitado recién con tipo y foto.

## 10. Reglas por plataforma

**Android.** Material 3, transiciones de página por defecto del SDK, gesto de atrás predictivo, ripple. Barra de navegación inferior de 80 px. Notificaciones con canal propio por tipo (ofertas, estado de servicio).

**iOS.** Scroll con rebote, retroceso por borde, hojas modales con grabber y esquinas de 28 px, texto dinámico respetado. Háptica de selección en los cambios de segmento. Áreas seguras (isla dinámica, indicador de inicio) respetadas con `SafeArea`; ningún control primario debajo de 34 px del borde inferior.

**iPad.** Navegación en riel lateral (`NavigationRail`), extendido con etiquetas en horizontal (>= 840 px). Contenido de lectura acotado a 720 px y centrado. Maestro-detalle en dos paneles para servicios y perfil en horizontal. Soporte de Split View: el layout responde al ancho real de la ventana, no al del dispositivo. Clases de ancho: compacto < 600, medio < 840, expandido >= 840 (`ClasePantallaCampo`).

## 11. Checklist de "pantalla excelente"

- [ ] Tiene una sola acción principal, visible sin scroll.
- [ ] Lee roles de `PaletaCampo`; no hay hexadecimales ni `Colors.*` sueltos.
- [ ] Todo texto cumple AA (4,5:1); el texto de apoyo no baja de ese umbral.
- [ ] Bordes e íconos funcionales cumplen 3:1.
- [ ] Objetivos táctiles de 48 px (56 px de alto de botón en piloto; 72 px en controles de campo).
- [ ] Verificada en claro, oscuro y campo.
- [ ] Verificada con texto al 200 % sin cortes ni desbordes.
- [ ] Verificada en iPhone, Android compacto e iPad vertical y horizontal.
- [ ] Con movimiento reducido no hay desplazamientos ni bucles.
- [ ] Ninguna animación supera 300 ms salvo entrada de pantalla u hoja.
- [ ] Cada ícono sin texto tiene etiqueta accesible; el estado nunca depende solo del color.
- [ ] Estados cubiertos: cargando (esqueleto en cliente), vacío, error, sin conexión.
- [ ] En piloto lee de `drift` y escribe en el outbox; no espera a la red.
- [ ] Dinero y hectáreas en tipo decimal exacto; nunca `double`.
- [ ] Tiene test de widget y, si es un componente, golden test.
