---
name: diseno-movil-flutter
description: Principios, paleta, tipografía, movimiento, componentes y checklist de pantalla excelente para las apps Flutter de DronAgro (Android, iOS, iPad), con diseño limpio y sin sobrecarga visual. Usar antes de crear o rediseñar cualquier pantalla o componente, y al revisar una.
---

# Diseño móvil en Flutter — agrocom-field

Meta: una pantalla se entiende en dos segundos, se maneja con una mano, y se ve cuidada sin esfuerzo. Menos elementos, mejor elegidos.

La referencia completa (hex exactos, medidas, decisiones fechadas) vive en [`DESIGN.md`](../../../DESIGN.md) y `docs/diseno/` (`sistema-visual.md`, `componentes.md` §10, `especificacion-pantallas.md`, `guia-de-textos.md`). Este skill resume las reglas que una pantalla nueva o rediseñada tiene que cumplir sin releer todo eso; si un número de aquí y uno de `DESIGN.md` no coinciden, gana `DESIGN.md`.

## Principios

1. **Una acción principal por pantalla.** Un solo botón de énfasis; lo secundario es contorno o texto.
2. **Jerarquía por tamaño, peso y opacidad**, no por más colores. Dos niveles de énfasis como máximo por bloque.
3. **Espacio en blanco como herramienta.** Escala de espaciado fija de 4 dp (`EspaciadoCampo`); margen lateral de 16 dp en el piloto y 20 dp en el cliente, 24 dp o más en tableta.
4. **Honestidad de estado.** Cargando, vacío, error, sin conexión y éxito se diseñan antes que el caso feliz.
5. **Consistencia antes que creatividad.** Si existe un componente en `lib/nucleo/ui/` o `lib/nucleo/marketplace/ui/`, se usa; si falta, se agrega al catálogo (ver «Catálogo por niveles» abajo), no se improvisa en la pantalla.
6. **Texto corto, en español con acentos y tuteo.** El nombre visible de la app es «DronAgro» (Agrocom es el titular); cada flavor lleva su distintivo «Piloto» o «Cliente» (`EncabezadoDeMarca`). Vocabulario y ejemplos en `docs/diseno/guia-de-textos.md`.

## Dos registros, un sistema

| | `cliente` | `piloto` |
|---|---|---|
| Uso | Cotidiano, interior y exterior, también iPad | Lote, sol directo, guantes, RC de gama media, Android |
| Paleta de claro | Propia (`PaletaCampo.claroCliente`, verde profundo/bosque/tenue) | `PaletaCampo.claro` (verde `#347A36`) |
| Modo por defecto | Claro (no sigue el modo del sistema) | Claro (no sigue el modo del sistema) |
| Oscuro | Compartido con el piloto: un solo oscuro de alto contraste (ver abajo) | El mismo oscuro |
| Contraste mínimo | 4,5:1 texto normal, 7:1 en oscuro | 4,5:1 texto normal, 7:1 en oscuro |
| Táctil | 48 dp mínimo, botón principal 56 | 56 dp mínimo, 72 dp en los controles propios del modo campo |

Los dos flavors comparten tokens de forma, espaciado, tipografía y movimiento; lo que cambia es la paleta de claro y las medidas de `TemaCampo` (`TemaCampo()` para el piloto, `TemaCampo.cliente`).

### Los dos modos (no tres)

`ModoVisualCampo` tiene **dos** valores: `claro` y `oscuro`. El oscuro fusiona en una sola paleta lo que un diseño anterior separaba en «Oscuro» (fondo verde muy oscuro, no negro puro) y «Campo AAA» (alto contraste): hoy es un fondo casi negro y neutro (`#0A0D0B`, superficies `#141917` y `#1A201D`, decisión del dueño del 2026-11-30) con el contraste y los acentos vivos del alto contraste, sin sombra (el borde de 1 px separa las superficies). El fondo no es verde para que la cabecera, el acento y la selección se distingan de él en vez de fundirse en una sola paleta. Si un documento o una captura vieja habla de tres modos o de «Campo AAA» como algo elegible aparte, es una referencia histórica (`docs/diseno/tokens/`, `especificacion-pantallas.md`): la paleta vigente es la de `lib/nucleo/ui/paleta_campo.dart`.

## Paleta y la regla del ámbar

- **Verde de marca** para identidad (cabeceras, navegación activa, enlaces, progreso).
- **Un solo verde en las dos apps:** green-900 `#0F3D2A` en cabeceras y green-700 `#1B6B43` en acentos y botones, también en el claro del piloto (decisión del dueño, ADR 0029: ahí mide AA 6,5:1; el oscuro de campo sigue AAA). No se inventan verdes por flavor.
- **60/30/10:** 60 % neutros (fondo, superficies blancas, mapa), 30 % verde (cabeceras, casillas green-100, selección, botones verdes), 10 % ámbar. Una pantalla «toda blanca» sin verde está mal.
- **Ámbar, el 10 % donde va la atención del usuario:** el CTA principal del flujo del marketplace (`BotonPrimarioCampo` tono `accion`: Publicar, Continuar, Ofertar, Ver y ofertar, Aceptar o Contraofertar en la negociación, Ingresar), los contadores y lo que pide respuesta («3 ofertas», «Tu turno», lo sin leer), el precio de la contraparte en la negociación (`TarjetaPrecioContraparteCampo`), lo elegido (`MarcaElegidaCampo`, la casilla de `OpcionGrandeCampo`), lo urgente o que vence hoy, las estrellas doradas y las alertas. Nunca un bloque grande ni texto ámbar sobre blanco (2,04:1): relleno ámbar con `sobreAmbar` o `ambarContenedor` con su texto.
- **Las acciones secundarias van siempre en verde** (`BotonSecundarioCampo`, contorno de 1,5 y texto en el acento). En el cliente **ningún botón va en grafito**; el piloto conserva su secundario neutro propio.
- **Semánticos**: éxito, alerta, error e información, siempre con ícono o texto además del color — el color nunca es el único portador de significado.
- Un color nuevo no entra sin su ratio medido con la fórmula WCAG (`ContrasteWcag`) y su test en `test/nucleo/ui/paleta_campo_test.dart`.

## Tipografía

Manrope para texto humano y JetBrains Mono para toda cifra (hectáreas, Bs/ha, totales, fechas, calificación), empaquetadas en `assets/fonts/` — sin depender de fuentes del sistema ni de red. Estilos en `TipografiaCampo` (`tituloPantalla`, `cuerpo`, `etiqueta`, `cifraGrande`…; ver DESIGN.md §4 para la tabla completa). Mínimo 14 sp en cuerpo, 12 sp en leyendas. Soporta la escala de fuente del sistema hasta 200 % sin romper el layout.

## Movimiento

- Duración 100 a 320 ms (`MovimientoCampo`): `toque` 100 ms, `rapida` 160 ms, `media` 240 ms, `lenta` 320 ms para entrada de pantalla u hoja.
- Curvas: `entrada` para lo que aparece, `salida` para lo que se va, `movimiento` para lo que ya está en pantalla y se desplaza.
- Transiciones de página con `TransicionesCampo.detalle()` (maestro → detalle) o `.modal()` (pantalla completa que se apila); ninguna pantalla construye su propio `PageRouteBuilder`.
- Respetar "reducir movimiento" (`MovimientoCampo.duracion(context, d)` cae a `Duration.zero`): los desplazamientos, escalas y el barrido del esqueleto se detienen, pero la opacidad y el color siguen cambiando.
- Esqueletos (`EsqueletoCampo` y variantes) en lugar de spinners de pantalla completa — solo en lecturas en línea (flavor cliente y superficie del proveedor); el piloto lee de `drift` y no muestra esqueleto.
- Nada de animación que bloquee una acción ni que corra en bucle sin motivo, salvo el esqueleto y el indicador de sincronización activa.

## Catálogo por niveles (atomic design)

Todo vive en `lib/nucleo/ui/componentes/` (archivo `*_campo.dart`, importado por el barril `componentes_campo.dart`) o en `lib/nucleo/marketplace/ui/` cuando es específico del mapa o de una oferta. **Ningún componente del catálogo lee un bloc ni decide una regla de negocio**: recibe todo por parámetros y el estado vive en el `presentation/` de la feature que lo usa.

- **Átomos**: la pieza más chica con su propio rol visual — un botón, un contador, un chip, un avatar, el toque (`PresionableCampo`). No dependen de otro componente del catálogo.
- **Moléculas**: combinan átomos con una API propia — un campo de formulario, un selector de cantidad, una tarjeta resumen, un calendario.
- **Organismos**: agrupan varias moléculas para resolver un bloque completo de una pantalla — `MapaConHojaCampo`, `TarjetaOfertaCampo`, la barra inferior adaptativa. Casi todos los bloques de una pantalla concreta (el encabezado de «Publicar solicitud», las secciones del Inicio) son privados de esa pantalla y no entran al catálogo; solo documenta aquí lo que otra pantalla puede reutilizar tal cual.

El catálogo completo, con archivo y API de cada pieza, está en `docs/diseno/componentes.md` §10 (tabla átomo/molécula/organismo) y §1-9 (resto de componentes). Antes de crear algo nuevo:

1. Busca si ya existe algo parecido (`grep` en `lib/nucleo/ui/componentes/` y `lib/nucleo/marketplace/ui/`, y lee `componentes.md`).
2. Si no existe, decide el nivel (átomo, molécula u organismo reusable) y créalo en el directorio que corresponde, con tokens de `PaletaCampo` / `TipografiaCampo` / `TemaCampo` — nunca un hex, un tamaño o un radio sueltos.
3. Agrégalo al barril (`componentes_campo.dart`) y documéntalo en `docs/diseno/componentes.md` §10 (y en `DESIGN.md` §10 si cambia algo de nivel de sistema).
4. Escríbele una prueba de widget en `test/nucleo/ui/` (golden si es visual); los goldens se regeneran una sola vez, al final de la pantalla que lo estrena.
5. Si necesitas un paquete nuevo para construirlo (animación, gráfico, ícono), primero revisa qué trae Flutter y Material 3; si de verdad hace falta, búscalo con `find-skills`, evalúa mantenimiento/licencia/tamaño/soporte iOS-Android-iPad y documenta la decisión en un ADR de este repo (`arquitectura-flutter`). Sin ADR, no entra.

## Patrones obligatorios

Estos patrones ya están resueltos en el catálogo; una pantalla nueva los reutiliza en vez de inventar su propia versión.

- **Mapa + hoja de tres alturas** (`MapaConHojaCampo`): lo que acompaña a un mapa (lista, formulario) va en una hoja no modal sobre él, nunca debajo en una lista aparte. Con `compacto` (Propiedades, inicio del piloto) la hoja tiene tres alturas —mínima (asa y título, el mapa casi entero a la vista), media y alta— y los controles son los de `controles_mapa_campo.dart` al estilo Apple Maps: superficie translúcida con desenfoque, botones de 44 visibles con el área táctil de 48/56/72 alrededor, agrupados en una cápsula vertical y sin +/− salvo con lector de pantalla. Propiedades del cliente es solo mapa a sangre, sin conmutador Lista | Mapa.
- **Fecha en tres cuadros** (`SelectorFechaTresCuadrosCampo`): toda fecha que el cliente elige va en una fila «Año | Mes | Día» del alto de un campo; cada cuadro abre una hoja de media pantalla como mucho con sus opciones, y el estado vive en el cubit (`FechaEnCuadros`).
- **Fotos por cultivo** (`ImagenesCampo.deCultivo`): toda miniatura de propiedad o cultivo (inicio, propiedades, pasos de publicar) lleva la foto de su cultivo. Los productos no llevan foto, van con ícono.
- **Toque con feedback** (`PresionableCampo`): toda tarjeta o fila tocable se encoge a 0,97 en 120 ms mientras se presiona, y no escala con «reducir movimiento».
- **Cabecera con pasto** (`CabeceraVerdeCampo(conPasto: true)`): las páginas con cabecera de las dos apps llevan la banda verde con la textura de pasto y radio 32 solo abajo, en claro y en oscuro (en el oscuro, bajo un velo de 0,80 a 0,85 que deja el título blanco en AAA). En la banda va solo el título; lo que antes iba en la esquina pasa a pastillas bajo el título (`CabeceraPaginaCliente` + `PastillaCabecera` en el cliente) o al cuerpo. Publicar solicitud usa la banda con flecha, título y «✕» en la misma fila. Las excepciones a sangre son el Inicio del cliente (saludo con foto), Propiedades y el inicio del piloto (mapa).
- **Carrusel con peek** (patrón «Mis campos» del inicio): tarjetas de ancho fijo para que la siguiente asome cortada, margen de pantalla por dentro, detención tarjeta por tarjeta con la física de la plataforma, sin avance automático ni animación decorativa, y una casilla «Ver todas» al final que lleva al destino que ya existe (nunca duplica la lista).
- **Botones**: un solo principal por pantalla. En el flujo del marketplace, `BotonPrimarioCampo` ámbar; en las páginas de Perfil, Cuenta y Configuración, `BotonPrimarioCampo(tono: TonoBotonCampo.marca)` verde (lo elige `PaginaPerfilCampo.tonoPrincipal`). `BotonSecundarioCampo` siempre en verde (en el piloto, `enAcento: true`). Lo irreversible (eliminar cuenta, cerrar sesión) va en tono de error.
- **Páginas de información** (`PaginaPerfilCampo`): todo lo que sale del Perfil o de su menú ⋮, en los dos flavors, usa esta plantilla: cabecera verde con volver y la textura de pasto (`CabeceraVerdeCampo(conPasto: true)`, también en el oscuro), tarjetas blancas y grupos de filas (`GrupoFilasCampo` + `FilaAjusteCampo` con casilla green-100), la escala única `EscalaPaginaCampo` (nada de `textTheme` sueltos) y el botón principal verde al pie. Cada opción vive en un solo sitio: configuración en el menú ⋮, lo de la cuenta en la página (lo vigilan `perfil_un_solo_sitio_test` y `perfil_paginas_simetria_test`).
- **Cabecera de perfil** (`CabeceraPerfilCampo`): la misma en cliente y piloto (foto con pasto bajo velo suave, insignia, avatar, nombre, estrellas doradas, menú ⋮); el velo denso solo en el oscuro de campo.
- **Calificaciones**: una sola pantalla y un solo resumen tipo Play Store (`CalificacionesPantalla`, `ResumenCalificacionesCampo`) en las dos apps, con las mismas cifras y tipografía.
- **Inicio del piloto**: el mapa a sangre por detrás de la barra de estado es la capa principal; disponibilidad en una pastilla de 44, campana con contador ámbar, controles en la cápsula translúcida y las solicitudes en la hoja de tres alturas, sin alternativa de lista.
- **Selección compacta**: lo visible es chico y el área táctil se logra con margen tocable alrededor (48 en el cliente, 56 en el piloto): `OpcionSeleccionableCampo` (40/48 visibles), `ChipCompactoCampo` y `FiltroChipCampo` (píldoras de 32-36), `OpcionGrandeCampo` (56) y el `chipTheme` del tema para los chips de Material. Lo elegido va en green-100 con borde verde y la marca ámbar.
- **Estados**: toda pantalla en línea define carga (esqueleto con la forma del contenido), vacío (ícono, título, un dato útil y un CTA), error (qué pasó y qué hacer, con reintento) y sin red (banner ámbar, qué sigue funcionando y qué queda en cola); el piloto no muestra esqueleto, lee de `drift`.

## Adaptativo

Teléfono (menos de 600 dp): una columna, navegación inferior. Tableta e iPad (600 dp o más, `ClasePantallaCampo`): riel lateral (`NavegacionAdaptativaCampo`), ancho máximo de lectura de 720 dp, maestro-detalle en dos paneles donde aplique (p. ej. el mapa fijo a la izquierda y el formulario en un panel de 420 dp en «Publicar solicitud»). Soporte de Split View: el layout responde al ancho real de la ventana, no al del dispositivo. Áreas seguras, notch e isla dinámica respetadas; el teclado abierto nunca tapa el campo activo.

## Rendimiento

60 fps en el RC de gama media: constructores `const`, listas con `builder`, imágenes con tamaño decodificado acotado, sin sombras ni blur apilados en listas largas, `RepaintBoundary` solo donde el perfil lo justifique. Revisar con el perfilador antes de agregar un paquete de animación.

## Checklist de pantalla excelente

- [ ] Una acción principal clara; nada compite con ella. En el cliente, el ámbar aparece solo ahí (y en el contador de notificaciones); toda secundaria es verde.
- [ ] Usa solo componentes y tokens del catálogo (`context.paleta`, `TipografiaCampo`, `TemaCampo`); sin hexadecimales ni medidas sueltas.
- [ ] Si tiene mapa, abre a pantalla completa con `MapaConHojaCampo` y su botón de 48. Si tiene una fecha, usa `SelectorFechaTresCuadrosCampo`.
- [ ] Toda tarjeta o fila tocable tiene `PresionableCampo`.
- [ ] Contraste medido y anotado; no depende solo del color.
- [ ] Estados vacío, cargando, error, sin conexión y éxito diseñados.
- [ ] Texto escalado al 130 % y 200 % sin desbordes; nombres largos probados.
- [ ] Áreas táctiles de 48 dp (56 dp en piloto, 72 dp en sus controles de modo campo) y etiquetas semánticas.
- [ ] Verificada en claro y oscuro.
- [ ] Teléfono y tableta/iPad revisados; áreas seguras respetadas.
- [ ] Movimiento propositivo, con alternativa para reducir movimiento.
- [ ] Goldens y capturas de simulador y emulador revisados por `qa-visual`.
- [ ] Textos con acentos, tuteo y sin jerga técnica (ver `guia-de-textos.md`).
- [ ] Perfil de rendimiento sin caídas de cuadros en el flujo principal.

## Cómo llevar una pantalla existente al sistema nuevo

Varias pantallas del cliente ya usan los átomos del catálogo (`BotonPrimarioCampo`, `BotonSecundarioCampo`, `CabeceraVerdeCampo` o `CabeceraPerfilCampo`, `BarraProgresoCampo`) pero todavía no adoptaron los patrones más nuevos — Perfil, Seguimiento, Chat, Calificar e Historial, y toda pantalla del piloto que no pasó por esta ola. Para llevarla al sistema nuevo:

1. **Confirma qué le falta, no asumas que está rota.** Revisa qué componentes usa hoy (`grep` del nombre de la pantalla) contra la lista de «Patrones obligatorios» arriba: puede que ya tenga el botón correcto y solo le falte el mapa expandible o el calendario plegable.
2. **Copia el patrón de la pantalla ya rediseñada más parecida**, no reinventes: Inicio para un resumen con tarjeta destacada y carrusel, Propiedades para una lista con mapa, «Publicar solicitud» para un formulario por pasos con calendario y precio.
3. **Mapa:** si pinta uno a sangre o en miniatura sin `MapaConHojaCampo`, envuélvelo y mueve la lista o el detalle que lo acompaña a la hoja; agrega el botón de pantalla completa.
4. **Fecha:** si usa un selector de fecha propio, cámbialo por `SelectorFechaTresCuadrosCampo`.
5. **Ámbar fuera de lugar:** si algo que no es el botón principal ni el contador de notificaciones está en ámbar, bájalo a verde (`BotonSecundarioCampo` o el rol `acentoTexto`/`exito` de `PaletaCampo`).
6. **Toque:** agrega `PresionableCampo` a toda fila o tarjeta tocable que todavía use solo `InkWell` o `GestureDetector` sin el encogido.
7. **Estados:** confirma que carga, vacío, error y sin red existen y usan el catálogo (`EsqueletoCampo`/variantes, `ChipNotaCampo`, `BannerSinSenalCampo`, `ListaPaginadaCampo`), en vez de un `CircularProgressIndicator` a pantalla completa o un texto plano.
8. **Piloto:** el catálogo es el mismo; lo que cambia es el tema (`TemaCampo()` sin `.cliente`) y las medidas táctiles. No le copies la paleta ni los patrones exclusivos del cliente (carrusel con peek, fotos por cultivo, ámbar restringido): el piloto sigue con su paleta y su botón secundario propios.
9. **Verifica y documenta:** actualiza o crea los goldens, pide la revisión de `qa-visual` con capturas, y si agregaste o cambiaste un componente del catálogo, anótalo en `docs/diseno/componentes.md` §10 y, si corresponde, en `DESIGN.md` §10 con la fecha.
