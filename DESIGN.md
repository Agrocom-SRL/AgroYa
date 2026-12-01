# DESIGN.md · DronAgro

Guía de diseño viva del proyecto. Cualquier cambio de UI la consulta antes y la actualiza después. Los valores vigentes de cada rol viven en `lib/nucleo/ui/paleta_campo.dart` (`PaletaCampo`) y `colores_campo.dart`; `docs/diseno/tokens/tokens.json` conserva el handoff original de los valores (claro, oscuro y el antiguo modo campo por separado), hoy fusionados en `PaletaCampo.oscuro` — ver §7. La especificación por pantalla está en `docs/diseno/especificacion-pantallas.md`.

## 1. Producto
- DronAgro (titular: Agrocom) es un marketplace de fumigación con drones por negociación, con dos apps: cliente y piloto. Cada una se rotula a primera vista con el distintivo «Cliente» o «Piloto» junto al nombre (`EncabezadoDeMarca`, `DistintivoRol`) y lista lo que su rol puede hacer (`ListaDeCapacidades`).
- Flujo: publicar lote → ofertas → hasta 5 rondas → elegir piloto → contrato en ejecución (el trabajo en el lote queda entre las partes) → trabajo terminado o rescisión → calificación o reclamo. Monto acordado = hectáreas solicitadas × precio acordado.
- Sin cobro dentro de la app: el pago es directo entre cliente y piloto. Todos los textos van en español (Bolivia, moneda Bs) y neutro; la redacción sigue [`docs/diseno/guia-de-textos.md`](docs/diseno/guia-de-textos.md).
- Contexto de uso: a pleno sol y con una mano; las dos apps son en línea y, sin red, dicen «Sin señal» con una salida clara.

## 2. Principios
1. **El número manda.** Hectáreas, Bs/ha, totales y rondas van en JetBrains Mono, grandes y alineados. Siempre que haya un precio por ha, se muestra también el total.
2. **Acciones al alcance del pulgar.** El CTA principal va abajo, con 56 de alto. La información arriba y las decisiones abajo.
3. **Un solo primario por pantalla.** Verde para la acción principal, grafito para estructura y ámbar solo para lo que pide atención.
4. **Negociar es conversar.** Las rondas se muestran como burbujas, no como tablas.
5. **Funciona sin red.** El estado de conexión es visible, y lo que se puede guardar en cola se guarda y se dice.
6. **Accesible por defecto.** Contraste AA en claro y oscuro, AAA en modo campo. Áreas táctiles de 48 como mínimo (72 en modo campo).

## 3. Color · Industrial AgTech
Regla 60 / 30 / 10:
- 60 %: fondo y superficies neutras.
- 30 %: grafito para estructura (cabeceras de ticket, filtros activos, FAB secundario).
- 10 %: verde para acciones y ámbar para alertas.

No uses fondos completamente verdes, neón ni degradados decorativos.

Dos modos (`ModoVisualCampo`): **claro** y **oscuro**. El oscuro fusiona en una sola paleta lo que el handoff original separaba en «Oscuro» y «Campo AAA» (detalle en §7); por eso sus valores son los de alto contraste. Su fondo es casi negro y neutro y sus superficies apenas teñidas, para que los verdes (cabecera, acento, selección) se distingan del fondo.

| Rol | Claro | Oscuro |
|---|---|---|
| bg | #F3F5F1 | #0A0D0B |
| surface / surface2 | #FFFFFF / #E9EEE7 | #141917 / #1C2320 |
| primary (correcto) | #347A36 | #8EE08F |
| graphite | #29343A | #1C2320 |
| amber (advertencia) | #F5A623 | #FFC547 |
| info | #2785C7 | #8CCBF2 |
| error | #DC4545 | #FF9494 |
| text / text2 | #202A2E / #68756D | #FFFFFF / #D7E2D9 |
| border | #DDE4DC | #2E3833 |

Cada color de acento tiene su `container` y `onContainer` (ver tokens) para chips y avisos.

### Claro del cliente

El flavor `cliente` usa en claro su propia paleta (`PaletaCampo.claroCliente`, `tokens.json` → `color.lightCliente`, handoff «DronAgro Cliente»); el oscuro es común a los dos flavors.

| Token | HEX | Uso | En código |
|---|---|---|---|
| green-900 | #0F3D2A | Cabeceras, pestaña activa, contadores, tarjeta de total | `cabecera`, `navegacionActiva`, `sobreAcentoContenedor` |
| green-700 | #1B6B43 | Bordes de selección y foco, enlaces, barra de progreso | `acento`, `acentoTexto`, `exito` |
| green-100 | #E1EDE3 | Chips seleccionados, pastillas de estado, casillas de ícono | `acentoContenedor` |
| green-text-on-dark | #CFE3D4 | Texto secundario sobre green-900 | `sobreCabeceraSecundario` |
| graphite | #1F2623 | Texto principal | `texto`, `sobreAmbar` |
| muted | #5E6A64 | Texto secundario | `textoSecundario` |
| bg / surface | #F3F5F1 / #FFFFFF | Fondo y tarjetas | `fondo`, `superficie` |
| border | #DDE3DC | Divisores y bordes de tarjeta | `borde` |
| skeleton | #E6EAE4 / #EEF1EC | Bloques de carga | `esqueleto`, `esqueletoBrillo` |
| amber | #F5A524 | Acción principal y el 10 % que resalta: la marca de lo elegido, el contador de notificaciones, los contadores que piden una acción en una lista («3 ofertas»), urgente y pendiente (siempre como relleno con `sobreAmbar`), más el mes actual del gráfico de «Mis solicitudes» | `ambar` |
| amber-text | #8A5A00 | Advertencia («Muchos obstáculos») | `alerta` |
| star | #B87A00 | Estrella de calificación | `estrella` |

Los campos y controles conservan `bordeFuerte` #7A877D (3:1 contra fondo y superficie); `border` queda para tarjetas y divisores.

Post-it: `paper` #FFE680 → `paper2` #FFDA55, esquina `fold` #E8C13E y texto `onPaper`.

### Claro del piloto (ADR 0029)

El flavor `piloto` usa en claro `PaletaCampo.claroPiloto`: la misma familia que el claro del cliente, oscurecida donde hacía falta para que todo texto llegue a AAA (7:1) — el piloto trabaja siempre a pleno sol y con guantes, también en su claro, no solo en el oscuro. `fondo`, `superficie`, `ambar` y el resto de los fondos son iguales a los del cliente; cambia el texto y los cuatro semánticos:

| Token | Cliente (AA) | Piloto (AAA) | En código |
|---|---|---|---|
| muted | #5E6A64 | #47504C | `textoSecundario` |
| green-700 (acento) | #1B6B43 | #155535 | `acento`, `acentoTexto`, `exito`, `apoyo` |
| amber-text | #8A5A00 | #6B4600 | `alerta` |
| error | #A12727 | #902323 | `error` |
| info | #14577F | #135379 | `info` |

`texto` (#1F2623) ya era AAA y no cambia. Ratios y el porqué de cada ajuste en el ADR 0029.

Reglas:
- Nunca escribas un HEX en un widget: siempre usa tokens semánticos.
- El texto sobre un acento va en `on*` a opacidad completa. No apagues el texto con alpha.
- `text2` claro vale `#5F6C65` (el handoff traía `#68756D`, 4,4:1 sobre `bg`): AA sobre `bg`, `surface` y `surface2`.
- Los tonos vivos de error, info y ámbar son rellenos; como texto se usa la variante `on*Container` (`error`, `info`, `alerta` de la paleta).
- En mapas: verde = lote abierto o sano, ámbar = requiere atención o vence hoy. Aplica siempre el overlay `map-dim` para que se lean los pines.

### Nombres en el código

Los tokens viven en `lib/nucleo/ui/`; una pantalla lee `context.paleta` y nunca un HEX.

| Handoff | Código |
|---|---|
| bg, surface, surface2, border | `fondo`, `superficie`, `superficie2`, `borde` (más `bordeFuerte` para controles y `superficieElevada` para modales) |
| text, text2 | `texto`, `textoSecundario` |
| primary, onPrimary, primaryContainer | `acento`, `sobreAcento`, `acentoContenedor` (`acentoTexto` y `exito` para texto o ícono) |
| graphite, onGraphite | `grafito`, `sobreGrafito` |
| amber, amberContainer | `ambar`, `ambarContenedor` (`alerta` como texto) |
| info, error | `rellenoInfo`, `rellenoError` como relleno; `info`, `error` como texto |
| paper, paper2, paperFold, onPaper | `papel`, `papel2`, `papelDoblez`, `sobrePapel` |

Archivos: `paleta_campo.dart` (roles por modo y flavor, `PaletaCampo`), `colores_campo.dart` (colores base, del cliente y del modo campo), `tipografia_campo.dart` (`TipografiaCampo`), `tokens_campo.dart` (`EspaciadoCampo`, `RadioCampo`, `ObjetivoTactilCampo`, `ElevacionCampo`, `MovimientoCampo`), `tema_campo.dart` (`AgrocomThemeCampo.construir(modo:, flavor:)` y `TemaCampo`, con las medidas de componentes de cada flavor: `TemaCampo()` para el piloto y `TemaCampo.cliente`). Cada app pasa su flavor a `TemaVisualApp`.

## 4. Tipografía
- **Manrope** para la UI y **JetBrains Mono** para las cifras, empaquetadas en `assets/fonts/`. Los estilos se llaman `tituloPantalla` (H1), `valorDestacado` (H2), `tituloBloque`, `tituloSeccion`, `cuerpo`, `cuerpoSecundario`, `etiqueta`, `etiquetaMono` (overline), `cifraDisplay`, `cifraGrande`, `cifraMedia` y `cifraUnidad` en `TipografiaCampo`.

| Estilo | Tamaño / peso | Extra |
|---|---|---|
| Display número (`cifraDisplay`) | Mono 56/700 | −0.04em |
| H1 | 28/800 | −0.02em, interlineado 1.1 |
| H2 | 24/800 | |
| Título de barra | 17/800 | |
| Cuerpo | 15/500 | interlineado 1.5 |
| Cuerpo chico | 14 | |
| Etiqueta | 12/700 | |
| Overline | Mono 11/700 | +0.08em, mayúsculas |
| Número en tarjeta | Mono 20–26/700 | unidad en 12–14 |

Escala del cliente (sin color: lo pone la paleta): `saludo` 24/800, `tituloPagina` 20/800, `tituloSeccion` 17/800 (título de tarjeta), `botonPrincipal` 17/800, `etiquetaCampo` 14/700, `ayuda` 13/500, `minimo` 12/600, `cifraHeroe` mono 36/700, `cifraDato` mono 17/700, `cifraSecundaria` mono 13/500 y `cifraContador` mono 12/700.

- Formato numérico: separador de miles con punto (Bs 7.680) y decimal con coma (★ 4,9).

## 5. Forma, espacio y elevación
- **Radios** (`RadioCampo`):
  - `pildora` 28 (botones);
  - `tarjeta` 24;
  - `tarjetaFoto` 26 (tarjeta con foto a sangre del inicio del cliente);
  - `tarjetaCompacta` 18;
  - `campo` 16 (inputs);
  - `chip` 12 (chips y filtros);
  - `hoja` 32 (hoja inferior);
  - 22–24 (avatar en cuadrado redondeado).
- **Espaciado:** 4, 8, 10, 12, 14, 16, 20, 24. Márgenes laterales de 16 en el piloto y 20 en el cliente (`EspaciadoCampo.margenCliente`); las rejillas del cliente van con separación 10 (`EspaciadoCampo.rejilla`).
- **Componentes por flavor** (`TemaCampo`): el botón principal mide 56 con radio 28 (píldora) en el piloto y radio 18 con texto 17/800 en el cliente; el secundario, píldora de 56 en el piloto y 48 con radio 16 y borde de 1,5 en el acento en el cliente; el campo, radio 14 con foco de 2 en el piloto y de 1,5 en el cliente.
- **Elevación:** una sola sombra sutil (`ElevacionCampo`), sin sombra en modo campo. Prefiere borde de 1 px más sombra suave antes que sombras grandes.
- **Tamaño visible y área de toque:** un control puede verse más chico que su objetivo táctil; el objetivo se cumple con el área de toque invisible alrededor, no agrandando lo dibujado. Los controles flotantes del mapa (`ControlFlotanteCampo`) se ven de 44 con ícono de 22 y se tocan en 48 en el cliente, 56 con guantes en el piloto y 72 en su modo campo (ADR 0008); lo mismo los chips de filtro del piloto (32 visibles, toque en todo el alto de la fila).

## 6. Componentes
- **Botones:** primario (primary), secundario (surface con borde), texto (primary), destructivo (texto en error), especial (FAB grafito con "+" en ámbar).
- **Chip de estado** (`ChipEstadoMarketplace`, par `contenedorDe`): ok, warn, info, err o neutro, y `atencion` (relleno ámbar con texto grafito) para el contador accionable de una tarjeta («3 ofertas»). Píldora 12/700.
- **Listas de lo propio** («Mis solicitudes» del cliente; «Contratos» y «Mis ofertas» del piloto): una sola tarjeta, `TarjetaFotoEstadoCampo` con `detalles` de ícono (lugar, cultivo, superficie, piloto), la pastilla bajo el título y las cifras bajo un divisor (`DatoCifraCampo`, `AvanceHectareasCampo`); filtros en cápsulas con su cifra (`FiltroChipCampo`); el resumen de hectáreas en el pie de la cabecera (`ResumenHectareasCampo`, con `BarrasMesCampo`).
- **Filtro:** cápsula `FiltroChipCampo`; elegido en green-100 con borde de 1,5 en el acento y texto 800, sin elegir en superficie con el borde de la tarjeta.
- **Barra inferior:** 4 destinos por rol. En el piloto, indicador tonal de 56×30 en el activo; en el cliente, píldora green-900 de 64×30 con el ícono relleno en blanco y la etiqueta en green-900/800.
  - Cliente: Inicio, Propiedades, Solicitudes, Perfil.
  - Piloto: Mapa, Ofertas, Servicios, Perfil.
- **Hoja inferior** (`HojaInferiorCampo`, `mostrarHojaInferiorCampo`): radio 32, manija de 36×4, se arrastra. Es el patrón para todo lo que va sobre el mapa.
- **Stepper ±1** (`StepperCampo`): número en mono en el centro y botones de 56.
- **Burbuja de negociación** (`BurbujaNegociacionCampo`): cliente a la izquierda (surface) y piloto a la derecha (primary). Etiqueta "R# · QUIÉN", Bs/ha y total. Barra de 5 segmentos: hecho, turno (ámbar) y pendiente. Queda en el catálogo; las pantallas de negociación usan el historial a ancho completo.
- **Negociación** (piloto y cliente): `TarjetaPrecioContraparteCampo` (la oferta vigente de la otra parte, ámbar tenue), `IndicadorRondasCampo` (la única indicación de ronda y turno), `HistorialRondasCampo` (rondas en filas a ancho completo) y `TarjetaTotalCampo(liviana: true)`.
- **Ticket de pedido** (`TicketPedidoCampo`, filas `FilaTicketCampo`): cabecera grafito con el número de pedido y el estado en ámbar, filas clave/valor, separador punteado y el total con «Bs» delante en Manrope (`CifraCampo.prefijo`). Se usa en comparar ofertas y en precio final.
- **Post-it de oferta** (`PostItOfertaCampo`): amarillo, esquina doblada, rotación de ±1° y badge "ELEGIDO". Recrearlo en código, nunca como imagen.
- **Collage de fotos** (`CollageFotosCampo`, fotos `FotoCollageCampo`): grid 2fr/1fr, gap 4, radio 18: foto grande, foto y bloque ámbar con dato. Las fotos llevan la hora en una etiqueta mono.
- **Hoja arrastrable** (`HojaArrastrableCampo`): la hoja inferior no modal que vive sobre el mapa; se arrastra entre el encabezado y la lista completa y se controla con un `DraggableScrollableController`.
- **Mapa con hoja** (`MapaConHojaCampo`): el mapa a pantalla (o a pantalla completa con `MapaConHojaCampo.abrir`) y el contenido en una hoja no modal de dos alturas, media pantalla y página completa, más una mínima con el asa y el título. Fondo `bg`, radio superior 32, asa de 44×5; se suelta con la física del gesto (se arrastra desde el asa o desde el contenido) y cambia de altura también con un botón y con las acciones del lector de pantalla. El mapa se acomoda al espacio libre: su centro queda a la vista. Todo mapa del cliente se abre a pantalla completa con un botón visible («Ver el mapa en pantalla completa»).
  - **Variante compacta, como Apple Maps** (`compacto: true`; Propiedades del cliente y el inicio del piloto): tres alturas con la mínima (asa y título, 85 a 110 dp sobre la barra de pestañas según el lado táctil) para ver el mapa casi entero; hoja translúcida con el mapa desenfocado detrás (opaca en el modo campo) y título 20/800; controles flotantes chicos (`BotonMapaCampo`) y las acciones de la derecha en una sola cápsula (`GrupoBotonesMapaCampo`). Sin botones +/−: el zoom es con el gesto de pellizcar, y los botones aparecen dentro de la misma cápsula solo con la navegación accesible del sistema (lector de pantalla o acceso con interruptores), que no puede pellizcar.
- **Controles flotantes del mapa** (`SuperficieFlotanteCampo`, `BotonMapaCampo`, `GrupoBotonesMapaCampo`, `AccionMapaCampo`): superficie elevada translúcida (84 %, 94 % en el modo campo) con desenfoque de 16 detrás, filo de 0,5 y la sombra suave de nivel 2; círculo de 44 o cápsula vertical de 44 de ancho con un filo entre acciones; ícono de 22 en el color del texto. En el piloto, la pastilla de disponibilidad y la campana usan la misma superficie y la misma altura visible.
- **Pestañas** (`PestanasCampo`): carril de superficie 2 con la opción elegida elevada y una cifra mono opcional («Activas 3»). Alto 56, 72 en campo.
- **Banner de red** (`BannerSinSenalCampo`): fondo ámbar y texto "Sin señal · …" en la parte superior.
- **Catálogo del cliente** (átomos, moléculas y organismos; detalle en `docs/diseno/componentes.md`): `BotonPrimarioCampo`, `BotonSecundarioCampo`, `ContadorCampo`, `OpcionSeleccionableCampo`, `ChipEstadoMarketplace` (pastilla, con `TonoEstado.sobreFoto`), `AvatarFoto`, `CampoFormularioMarketplace` (con «(opcional)»), `GrupoOpcionesCampo`, `IndicadorPasosCampo`, `AccesoRapidoCampo`, `BotonIconoContadorCampo`, `TarjetaFotoProgresoCampo`, `TarjetaMiniaturaFotoCampo`, `SelectorCantidadCampo` (−/+ de 48 o 52 sobre un `Decimal`), `TarjetaTotalCampo` (total en green-900), `TarjetaResumenCampo` con `FilaResumenCampo` (con encabezado de foto opcional), `FilaSeleccionableCampo` (con ícono o miniatura), `SelectorFechaTresCuadrosCampo` (año, mes y día), `TarjetaOfertaCampo` y `BarraInferiorCampo`.
- **Botones del cliente:** la acción principal es ámbar (`BotonPrimarioCampo`, una por pantalla); las secundarias van en verde, contorno de 1,5 y texto green-700 (`BotonSecundarioCampo` con `TemaCampo.cliente`). Ningún botón del cliente va en grafito; el piloto conserva su secundario neutro.
- **Piezas de Propiedades y Agregar propiedad** (cliente, 1d y 1e): Propiedades es solo el mapa a sangre (sin cabecera ni conmutador de lista) con la variante compacta de `MapaConHojaCampo`; `TarjetaFotoFilaCampo` (foto de 84, cifra mono, nota con ícono y chevron), `CampoSelectorCampo` (campo que abre una lista), `MapaPuntosCampo` (un pin por propiedad: cada propiedad es un punto) y `MapaPuntoCentralCampo` (pin fijo en el centro; se mueve el mapa).

## 7. Patrones
- **Formularios:** pasos visibles (`IndicadorPasosCampo`, bajo la banda; en «Publicar solicitud», la banda de pasto con la flecha de volver, el título y la ✕ de cerrar en una fila y «N de 4» debajo del título), etiqueta encima del campo, campo activo con borde en el acento y el total estimado en su tarjeta clara (`TarjetaTotalCampo(liviana: true)`) antes del resumen y del CTA. Una acción que termina un flujo en línea abre su confirmación a pantalla completa (la de publicar: la foto a sangre arriba con radio 32 abajo y, sobre el fondo claro, el check green-100, el título y lo publicado en una tarjeta blanca).
- **Carga al enviar:** toda acción que envía información usa uno de dos métodos. (a) Los botones (`BotonPrimarioCampo`, `BotonSecundarioCampo`, `BotonPrincipalMarketplace`) aceptan `enviando` y `textoEnviando`: mantienen ancho y alto, muestran un indicador de 18 dp del color de su texto con el gerundio («Enviando…», «Guardando…», «Publicando…»), se deshabilitan sin cambiar de color, bloquean el doble toque y anuncian el gerundio como región viva; el cambio dura `MovimientoCampo.rapida` y es inmediato con «reducir movimiento». (b) Los envíos largos o que bloquean la pantalla (publicar la solicitud, registrar la cuenta del piloto, quitar un contacto) cubren la pantalla con `CapaEnviandoCampo` (velo de `paleta.fondo` al 72 %, tarjeta con indicador y mensaje, barra determinada si el avance se conoce) mediante `enviarConCarga` o `PantallaEnviandoCampo`, que además impiden salir con atrás; al fallar la capa se quita y el formulario queda como estaba, con su error. En el chat el mensaje propio aparece como burbuja atenuada «Enviando…» (`BurbujaTextoChatCampo(pendiente: true)`) sin bloquear la pantalla. Nada se reintenta solo ni se pierde lo escrito. Los esqueletos son para cargar páginas, no para enviar.
- **Estados vacíos:** icono en contenedor de 88, título, una frase con un dato útil y un CTA.
- **Errores:** dicen qué pasó, qué se guardó y qué hacer. Distingue lo que funciona sin red de lo que necesita red.
- **Carrusel de portadas:** 3 slides con avance automático cada 3,5 s, deslizables, con puntos que se pueden tocar. Pausa al interactuar y respeta "reducir movimiento".
- **Carrusel de tarjetas (cliente, «Mis campos»):** tarjetas de ancho fijo para que la siguiente asome cortada, el margen de la pantalla por dentro (la primera alinea con el contenido y al desplazar llegan al borde), detención tarjeta por tarjeta con la física de la plataforma y una casilla «Ver todas» al final que lleva al destino que ya existe. Sin avance automático ni animaciones decorativas.
- **Respuesta al toque:** las tarjetas y filas tocables se encogen a 0,97 en 120 ms con ease-out mientras se presionan (`PresionableCampo`); con «reducir movimiento» no escalan.
- **Temas:** Claro y Oscuro, elegido en Ajustes y persistido; los dos flavors arrancan en Claro. El Oscuro es el alto contraste AAA del antiguo «Campo» sobre un fondo casi negro y neutro (`#0A0D0B`, no negro puro), para que la cabecera, el acento y los contenedores verdes se distingan del fondo.
- **Pautas de UX:** zona del pulgar, un solo CTA ámbar al pie, simetría de espaciado, héroes y animación con propósito están en el skill `ux-buenas-practicas-movil`.

## 8. Iconografía e imágenes
- Material Icons redondeados (`Icons.*_rounded`) para todo lo genérico, sin mezclar con otras fuentes de íconos. Pasar a Material Symbols Rounded de peso 500 requiere sumar la fuente variable; queda como deuda.
- Íconos dedicados del dominio en SVG (ADR 0028), para lo que Material no cubre: la flota de drones Agras (T10 a T50), tanque de pulverizado, lote, cultivo, batería, mando RC, hectárea, check de equipo y piloto (persona con mando y dron). Viven en `assets/iconos/`, se pintan con `IconoAgrocom` (`lib/nucleo/ui/componentes/icono_agrocom.dart`) y comparten trazo (2 px, cuadrícula 24×24) entre sí y con el estilo "outlined" de Material. Son siluetas genéricas por categoría; nunca copian el isotipo real de un fabricante.
- Fotos reales del dron y del terreno. En la demo se usan fotos de Unsplash, y en producción vienen del backend.
- Fotos decorativas del cliente (`ImagenesCampo`): `dronMontana` en la tarjeta destacada del inicio y en la confirmación de una solicitud publicada y una foto por cultivo (`ImagenesCampo.deCultivo`) en «Mis campos», en las tarjetas de Propiedades y en la propiedad de cada paso de «Publicar solicitud» y de su confirmación. Los productos no llevan foto: van con ícono. Procedencia en `assets/imagenes/FUENTES.md`.
- Avatares de la demo: `avatarDemo(nombre)` (`lib/nucleo/marketplace/demo/avatar_demo.dart`) arma una URL de unavatar.io con un identificador inventado y un respaldo ilustrado de DiceBear; solo en datos demo, nunca en código de red. Sin foto, `AvatarFoto` muestra las iniciales en green-100/green-900.
- Los mapas usan el SDK del proyecto; la captura satelital del handoff es solo de demo.

## 9. Evitar
- Aspecto de app de jardinería o infantil, exceso de amarillo, fondos verdes completos.
- Tablas para negociar, varios CTA primarios, cifras en fuente proporcional.
- HEX sueltos, sombras exageradas, iconos de estilos mezclados.

## 10. Mantenimiento
- Las cifras de negocio se escriben con `CifraCampo` o los estilos `cifra*`.
- La vitrina (pestaña **Negociar** de `VitrinaCampoPantalla`, `negociacion_campo_vitrina.dart`) muestra los componentes nuevos; sus goldens están en `test/nucleo/ui/goldens/negociacion_*.png`.
- Cada componente nuevo se agrega aquí con su nombre en código.
- Si cambia un token, se actualizan `tokens.json`, `PaletaCampo` (o el archivo de `nucleo/ui` que lo lleve), el test de contraste y esta guía en el mismo cambio.
- Registro de decisiones:
  - 2026-12-01: las pantallas de acceso de las dos apps (portada, ingreso y registro) llevan una foto de fondo con velo que asegura el contraste del texto. Los campos de las páginas de edición del Perfil son limpios: solo una línea inferior, sin caja ni relleno, con la etiqueta flotante; en error y en foco la línea cambia de color. Los chips de filtro son cápsulas compactas de 36 dp de alto con el área de toque aparte, y «Mis ofertas» del piloto filtra con chips con cifra en lugar de pestañas. Los documentos del piloto son dos fotos: la cédula de identidad (obligatoria) y la licencia de conducir (opcional).
  - 2026-11-25: se adopta Industrial AgTech, que reemplaza el verde hoja #1F5F2E.
  - 2026-11-29: el cliente tiene su propio claro (handoff «DronAgro Cliente»: green-900/700/100, grafito #1F2623, ámbar #F5A524 solo en la acción principal y el contador de notificaciones) y medidas de componentes por flavor en `TemaCampo`; el piloto no cambia. Se agregan los componentes del catálogo del cliente y el inicio fotográfico (1b).
  - 2026-11-29: Propiedades (1d, lista y mapa) y Agregar propiedad (1e, pin central fijo) del cliente, con sus piezas en el catálogo (`docs/diseno/componentes.md`, §10).
  - 2026-11-30: «Publicar solicitud» con la ✕ a la derecha de la cabecera, el tipo de producto antes de los productos, la fecha en tres cuadros de año, mes y día (`SelectorFechaTresCuadrosCampo`) y la foto del cultivo en la propiedad de cada paso; las acciones secundarias del cliente quedan en green-700.
  - 2026-11-30: los mapas del cliente se abren a pantalla completa y el contenido que los acompaña va en una hoja de dos alturas (`MapaConHojaCampo`): Propiedades en modo mapa, Agregar propiedad y el paso 1 de «Publicar solicitud»; el mapa del detalle de la solicitud se abre a pantalla completa.
  - 2026-11-30: Mis documentos, Documentos y Estado de tu cuenta del piloto usan `PaginaPerfilCampo` con `TarjetaDocumentoMarketplace` (casilla green-100 del tipo, nunca la foto, más la pastilla del estado con ícono y texto), resumen de lo que falta, grupos «Por enviar» y «Enviados», un solo principal verde de marca al pie para el siguiente documento, secundarios verdes, la fecha de vencimiento en tres cuadros dentro de una hoja y acciones de 56 dp (72 en el oscuro de campo); el único ámbar es «Por vencer».
  - 2026-11-30: el inicio del piloto es solo el mapa, a sangre por detrás de la barra de estado, con la disponibilidad, pantalla completa, la campana, «Usar mi ubicación» y el zoom flotando en superficie blanca con sombra suave, y las solicitudes en la hoja de dos alturas con la búsqueda y los filtros; sin Lista | Mapa. 60/30/10 del inicio: mapa y superficies blancas; verde en pines abiertos, tarjeta elegida y filtros activos; ámbar solo en lo urgente o que vence hoy, el contador de la campana y «Ver y ofertar» con una solicitud elegida.
  - 2026-11-30: las páginas de información (`PaginaPerfilCampo`) llevan la cabecera de pasto del Perfil (`CabeceraVerdeCampo(conPasto: true)`, velo de la cabecera de 0,36 a 0,45, título blanco ≥ 4,5:1 sobre el verde más vivo del pasto); las demás cabeceras no cambian (el oscuro lleva pasto desde la revisión de abajo).
  - 2026-11-30: el mercado del piloto (inicio, detalle de la solicitud, ofertar y negociar, mapa del lote) adopta el lenguaje del cliente con medidas de piloto (56/72 dp, AAA): cabecera verde con saludo, campana, disponibilidad y Lista | Mapa; tarjetas con foto de cultivo (`TarjetaFotoFilaCampo` con insignias); mapa en `MapaConHojaCampo` con controles de 56; «Ofertar» ámbar y secundarios en verde (`BotonSecundarioCampo.enAcento`); precio con `SelectorCantidadCampo` y `TarjetaTotalCampo` como vista previa; nuevos `AvisoSolicitudesOcultasCampo` y `PastillaColaOferta`.
  - 2026-11-30: el piloto adopta la plantilla del perfil del cliente: `PaginaPerfilCampo` pinta la cabecera verde en los dos flavors (en el oscuro de campo, `#24562F` con el título blanco a 8,6:1; sin texto secundario en la banda), el botón principal de estas páginas es verde de marca en los dos, la cabecera del perfil del piloto cierra el velo al 94 % para que el texto blanco sea AAA sobre la foto, y `OpcionGrandeCampo` (72 dp) es la selección grande de la disponibilidad. Revisión del mismo día (pedido del dueño): en claro el piloto usa los mismos verdes del cliente (cabecera green-900 `#0F3D2A` con pasto y foto bajo el velo suave; acento, éxito y botón verde green-700 `#1B6B43`, AA 6,5:1 en lugar de AAA); el velo denso al 94 % y el AAA quedan para el oscuro de campo.
  - 2026-11-30: las pestañas Ofertas y Servicio del piloto y el servicio en el lote llevan la cabecera de pasto de Datos personales (`CabeceraVerdeCampo(conPasto: true)`, sólida en el oscuro de campo) con solo el título blanco en la banda; lo que antes iba como dato mono va debajo, dentro de la banda, en una pastilla: «N por responder» en ámbar (alerta, el 10 %) y «N en curso» en blanco; «80 ha · Soya» del servicio baja al cuerpo en mono 17/700. Escala clara: las cifras de cada negociación en mono 20/700 sobre su rótulo de 12, el vencimiento en ámbar de texto y negrita cuando te toca responder, los íconos de línea en 16; en «Datos del servicio» título de sección 17/800, rótulo 12/700 y dato 14/700 (precio y fecha en mono). El precio final del servicio deja el bloque green-900 y va en una tarjeta blanca con la cifra en mono 26/700.
  - 2026-11-30: pasada de diseño del resto del piloto (regla del dueño para la demo): la cabecera de pasto con solo el título en la banda llega al chat con el cliente (el lote baja a una pastilla blanca bajo el título), a «Mis notificaciones» (deja la AppBar por `PaginaPerfilCampo`), a la preparación del equipo y al error sin red del detalle de la solicitud. El detalle deja el bloque green-900: el precio del cliente va en `TarjetaPrecioContraparteCampo`, la misma pieza y los mismos textos de la negociación («Precio del cliente», «Bs 121/ha», «Total Bs 4.840 · 40 ha»), con cuántas ofertas tiene debajo, y el secundario dice «Aceptar Bs 121/ha» con la clave de la negociación. Nuevo átomo `ChipCompactoCampo` (píldora de 36 con el área táctil de 56, 72 en el oscuro de campo, 48 en el cliente): los filtros de Notificaciones y los grupos de la bandeja, con la cifra ámbar de lo sin leer (lo pendiente es el 10 %); lo sin leer va en negrita con un punto ámbar. Cifras con la unidad pegada en el perfil («2%») y en Mis drones («318/400», rótulo «Ciclos de batería» sin mayúsculas). Íconos de fila en la casilla green-100 de 36 (la distancia al lote, la bandeja) y la marca de la preparación en 24, como el chevron.
  - 2026-11-30: el trabajo del piloto adopta el lenguaje del cliente (ADR 0029): cabecera verde en Mis ofertas, Servicio, el servicio en el lote y la preparación; tarjetas con foto (`TarjetaFotoEstadoCampo` para las negociaciones, `TarjetaFotoProgresoCampo` con la foto del cultivo para los servicios); una sola acción principal ámbar por estado y las secundarias en verde de 56 (`BotonSecundarioCampo(enAcento: true)`); lo guardado en el teléfono se dice sin jerga («N envíos por subir» / «Todo enviado»); chat con el redactor del cliente; Notificaciones y la preparación como grupos de filas del catálogo; vacíos con `FotoDecorativaCampo`.
  - 2026-11-30: el acceso del piloto adopta el lenguaje del cliente: portada con foto a sangre (`ImagenesCampo.portadaPiloto`) y velos AAA (`SobreFotoCampo.veloMarcaAaa`/`veloTextoAaa`, 75 % o más bajo todo texto), ingreso en `LienzoAccesoPiloto` y registro con la cabecera de «Publicar solicitud» (✕ a la derecha), `IndicadorPasosCampo` y un solo CTA ámbar anclado al pie; ámbar solo en el CTA y las alertas, verde en distintivo, casillas, indicador y enlaces.
  - 2026-11-30: toda página que sale del Perfil o de su menú ⋮ usa `PaginaPerfilCampo` (cabecera verde con volver, tarjetas blancas sobre bg, escala única `EscalaPaginaCampo` desde `TipografiaCampo`); su acción principal es `BotonPrimarioCampo(tono: TonoBotonCampo.marca)` (green-700 con texto blanco, misma forma que el CTA ámbar) y el verde es el 30 % (cabecera, casillas green-100, selección green-100 con borde del acento); el ámbar queda para el CTA del marketplace y, aquí, solo como acento puntual (estrellas doradas `#F2B01E`, que complementan la cifra y no la portan, WCAG 1.4.11; avisos de alerta con ícono); lo irreversible va en tono de error.
  - 2026-11-30: los cuadros «Año | Mes | Día» de «Publicar solicitud» son superficies blancas de radio 14 con sombra de tarjeta, etiqueta e ícono en green-700 y borde de 2 green-700 con su hoja abierta; cada hoja usa el calendario de `date_picker_plus` (`YearsPicker`, `MonthPicker`, `DaysPicker`, semana desde el lunes) tematizado con tokens: elegido relleno green-700 con texto blanco, hoy con anillo green-700 y cifras en JetBrains Mono.
  - 2026-11-30: los mapas del cliente llevan zoom (+/− de 48, «Acercar el mapa»/«Alejar el mapa», con límites y sin animar con reducir movimiento) mediante `AmbitoMapaCampo` y `ControlesZoomMapaCampo`. Agregar propiedad suma `BuscadorLugaresMapaCampo`: un índice empaquetado de GeoNames, sin red ni GPS, que centra el mapa en el municipio o la localidad. El cultivo se elige con `MiniaturaCultivoCampo` (foto propia o ícono `cultivo` sobre green-100).
  - 2026-11-30: en «Publicar solicitud», la fecha deseada y la fecha límite se eligen en tres cuadros «Año | Mes | Día» (`SelectorFechaTresCuadrosCampo`) del alto de un campo; cada cuadro abre una hoja de media pantalla como mucho con sus opciones, y al cambiar año o mes el día se ajusta a la fecha válida más cercana.
  - 2026-11-30: el terreno declara sus obstáculos en tres niveles, el catálogo `limpieza` de HU-73 (Ninguno · Algunos · Muchos): en Agregar propiedad y en el paso Aplicación de Publicar, y en la tarjeta de Propiedades como «Terreno limpio», «Algunos obstáculos» o «Muchos obstáculos»; el segmentado apila el ícono cuando las etiquetas no entran en una fila.
  - 2026-11-30: Perfil y configuración, cada opción en un solo sitio. La página Perfil reúne lo propio de la cuenta en grupos de filas (`GrupoFilasCampo` + `FilaAjusteCampo`: casilla green-100, superficie radio 18 sin borde en el cliente, 56 dp en el piloto) y termina en Privacidad y datos y Cerrar sesión. La configuración de la app (Apariencia, Notificaciones, Huella o rostro, Permisos, Acerca de) vive solo en el menú ⋮ de la cabecera (`MenuConfiguracionCampo`); no hay página Ajustes ni lápiz de editar. Calificaciones usa la misma pantalla en las dos apps (resumen tipo Play Store con barras 5→1), con los tokens de cada flavor; debajo, las dos apps muestran cada reseña con el mismo componente (`ResenaCalificacionCampo`: tarjeta blanca, autor 14/700 grafito, estrellas doradas, fecha relativa y comentario en el gris suave de cuerpo); el cliente ve las que le dejaron los pilotos con el nombre visible del autor (ADR 0051 de `agrocom-api`). Sin calificaciones: «Todavía no tienes calificaciones».
  - 2026-11-30: la negociación comparte lenguaje en las dos apps (pedido del dueño). Piloto (`NegociacionPantalla`): cabecera de pasto (`CabeceraVerdeCampo(conPasto: true)`, como las páginas del Perfil) con el título corto «Negociación» en una línea y la solicitud debajo; el último precio del cliente sale de la cabecera y va arriba del cuerpo en `TarjetaPrecioContraparteCampo` (superficie `ambarContenedor`, cifra mono 36/700 con «Bs» en Manrope delante); una sola indicación de ronda y turno (`IndicadorRondasCampo`: «Ronda N de 5», pastilla ámbar «Tu turno» y la barra); el historial como lista compacta a ancho completo (`HistorialRondasCampo`: ícono de quién propuso en casilla green-100, nombre 14/700, «Ronda N» 13, Bs/ha en mono 17 y total en mono 13), sin burbujas de ancho parcial; el total en la variante clara `TarjetaTotalCampo(liviana: true)` con la nota de vista previa en una línea con ícono; una sola acción principal ámbar: «Aceptar Bs X/ha» si el selector tiene el precio del cliente (bajo el selector, una línea explica cómo contraofertar) o «Contraofertar Bs Y/ha» si lo cambiaste, con «Aceptar» como secundaria verde encima (nunca un botón gris deshabilitado). Cliente (hoja «Contraofertar»): la oferta del piloto en la misma `TarjetaPrecioContraparteCampo`, el selector sin «Bs» en mono, el mismo total claro y la misma regla de acciones (aceptar desde la hoja pasa por la confirmación de siempre); el detalle de una oferta muestra sus rondas con `HistorialRondasCampo` («Vigente» en la del piloto que espera respuesta). La moneda va en Manrope delante de la cifra mono (`CifraCampo.prefijo`): se acaba el doble espacio de «Bs  121». Prevalece el pedido del dueño sobre dos reglas previas: la banda de la negociación lleva pasto (antes, solo las páginas de información) y el ámbar suma la tarjeta del precio de la contraparte, la pastilla del turno y la marca «Vigente» además del CTA (sigue siendo el 10 %: ningún bloque grande va en ámbar ni en green-900).
  - 2026-11-30: «Mis solicitudes» (cliente) y «Servicio» (piloto) comparten lenguaje y piezas. Cabecera verde con pasto, la de las páginas del perfil (pedido del dueño; en «Servicio», bajo la pastilla blanca «N en curso»), con el resumen «Fumigado con DronAgro · 520 ha · en 4 servicios» en su pie y, en el cliente, los últimos seis meses en barras bajas con el valor sobre cada barra y el mes actual en ámbar (`ResumenHectareasCampo`, `BarrasMesCampo`, sin `fl_chart`; «Hectáreas y zonas» del piloto usa las mismas barras). Filtros en cápsulas con su cifra (`FiltroChipCampo`) en lugar del `SegmentedButton`. Tarjetas `TarjetaFotoEstadoCampo` con la foto del cultivo, `detalles` con ícono, pastilla bajo el título, chevron y cifras con escala clara (rótulo 12/600, cifra mono 17/700, total 20/700, unidad 12; el porcentaje con el «%» pegado: «61%»). Ámbar como 10 % (pedido del dueño, que amplía la regla del cliente): la pastilla rellena «3 ofertas» (`TonoEstado.atencion`) y el mes actual del gráfico; los demás estados en verde, neutro o información, y «En ejecución» del piloto pasa de ámbar a verde. `BarraProgresoCampo` lee la paleta también en el piloto (antes, colores fijos del modo campo).
  - 2026-11-30: pasada de diseño en todas las páginas del cliente (pedido del dueño para la demo del 1 de diciembre). Cabecera verde con pasto (`CabeceraVerdeCampo(conPasto: true)`, la de Datos personales) en toda página con cabecera, con solo el título blanco en la banda y lo demás debajo en pastillas (`CabeceraPaginaCliente` en `lib/cliente/comun/presentation/`: blancas con el texto de marca o, si piden respuesta, en `TonoEstado.atencion`); nada gris sobre el pasto ni apretado en la esquina: detalle de la solicitud (mientras carga o si falla), Ofertas (la solicitud y «Tu precio» bajan a pastillas), perfil público del piloto, Seguimiento, chat (la pastilla se oculta con el teclado), precio final, Calificar («Omitir» baja al pie como texto verde), Reportar un problema, Notificaciones (`nucleo`, también del piloto: «Marcar todas» baja al cuerpo y los filtros pasan a `FiltroChipCampo`) y Mis cultivos (`PaginaPerfilCampo`, con `MiniaturaCultivoCampo`). Publicar solicitud lleva la misma banda con la flecha, el título y la ✕ en una fila y «N de 4» debajo; el indicador de pasos va bajo la banda y, sin propiedades, el paso 1 no muestra el mapa. Sin bloques green-900 en el cuerpo: el total de Publicar pasa a `TarjetaTotalCampo(liviana: true)` y la confirmación a fondo claro con la foto arriba y una tarjeta blanca. Ámbar (10 %): la acción principal, lo urgente (borde y rayo del interruptor «Es urgente»), el contador de «Mis calificaciones» del inicio (`AccesoRapidoCampo.tonoContador`) y las pastillas que piden respuesta; «Editar precio» del detalle y «Chat» del seguimiento pasan a `BotonSecundarioCampo` verde y el precio final deja un solo principal (calificar baja a secundario si también se puede confirmar). Escala: rótulos 12/700 sobre la cifra mono protagonista (detalle, perfil del piloto, precio final) y la moneda delante en Manrope (`CifraCampo.prefijo`; también el total de `TicketPedidoCampo`). Selección compacta: las etiquetas de Calificar en píldoras de 36 visibles con 48 táctiles; los motivos del reporte en filas de 48 con check.
  - 2026-11-27: se agregan íconos dedicados del dominio en SVG (`flutter_svg`, ADR 0028), listas paginadas, el ciclo de envío (`BotonEnvioCampo`), avisos jerarquizados (`ChipNotaCampo`), transiciones de página (`TransicionesCampo`) y el mapa expandible (`MapaExpandibleCampo`). Detalle y ejemplos en `docs/diseno/componentes.md`.
  - 2026-11-30: Propiedades del cliente deja la opción de lista: sin cabecera verde ni conmutador Lista | Mapa, el mapa llega a sangre bajo la barra de estado y las propiedades (resumen «N · ha», ayuda y tarjetas) viven en la hoja; carga, vacío y fallo también van en la hoja con el mapa detrás. Se borra `SegmentadoSobreCabeceraCampo`, que solo usaba ese conmutador. «Agregar propiedad» sigue siendo la acción principal, anclada al pie.
  - 2026-11-30: los mapas a sangre (Propiedades e inicio del piloto) siguen a Apple Maps (pedido del dueño): controles chicos y translúcidos de 44 con el área de toque alrededor (48 cliente, 56/72 piloto), las acciones de la derecha en una sola cápsula (pantalla completa y «Usar mi ubicación» en el piloto), sin +/− salvo con navegación accesible, la pastilla de disponibilidad de la altura de los botones, marcadores de precio de 13 con relleno corto, buscador como cápsula rellena y filtros como chips de 32; la hoja suma la altura mínima (antes el inicio del piloto la tenía apagada y nunca dejaba ver el mapa entero) y es translúcida. Arranca a media altura: el mapa se acomoda sobre la hoja y encuadra los pines en ese espacio, así que no los tapa.
  - 2026-11-30: la vista previa de Apariencia enseña el 60/30/10 completo: neutros en fondo y tarjeta, verde en cabecera, casilla y enlace, y ámbar en el contador de avisos y la acción principal del mercado; debajo, una barra 60/30/10 con su leyenda («Neutros 60 %», «Verde 30 %», «Ámbar 10 %»). El título «Tema» sube a 17/800 para separar los tres niveles (17, 14 y 12).
  - 2026-11-30: se corrige la tabla de color y `docs/diseno/sistema-visual.md` para reflejar los dos modos vigentes (`ModoVisualCampo.claro` y `.oscuro`) en vez de los tres del handoff original; `docs/diseno/tokens/tokens.json` y `especificacion-pantallas.md` quedan marcados como el handoff tal como se entregó, no como fuente viva.
  - 2026-11-30: el piloto adopta la familia de color del cliente en su claro, oscurecida para AAA (`PaletaCampo.claroPiloto`, ADR 0029); el mapa de solicitudes, ofertar/negociación y el servicio en el lote migran sus piezas sueltas a `BotonSecundarioCampo` y `BurbujaTextoChatCampo`. El oscuro no cambia.
  - 2026-11-30: el registro de las dos apps pide el correo de respaldo (con la ayuda de para qué sirve, sin llamar «verificado» a nada) y cierra con el paso legal compartido `BloqueLegalRegistro` (`lib/nucleo/legal/presentation/`): «Soy mayor de 18 años» y la casilla explícita «Acepto los Términos y la Política de privacidad», sin marcar, como selección compacta (casilla de Material en el acento) con el área táctil de toda la fila, 48 dp en el cliente y 56 en el piloto; los enlaces green-700 abren una hoja con la versión en mono y la dirección copiable (no hay paquete para abrir el navegador). Sin red, aviso ámbar «Necesitas conexión para registrarte» con «Reintentar»; si el servidor avisa que los términos cambiaron, aviso ámbar sobre las casillas y la aceptación desmarcada. El ámbar sigue solo en el CTA y en los avisos.
  - 2026-11-30: pedido del dueño sobre el oscuro y la selección. (a) El oscuro tenía todo del mismo verde: su fondo pasa a casi negro neutro `#0A0D0B` (no negro puro), superficies `#141917`/`#1A201D`, `superficie2` y grafito `#1C2320`, borde `#2E3833`; la cabecera `#24562F` queda a 2,3:1 del fondo y el texto sigue AAA (blanco 19,5:1, secundario 12:1 o más, acento 10:1 o más). (b) Las páginas de información pintan el pasto también en el oscuro, bajo un velo de la cabecera de 0,80 a 0,85: es el mínimo que deja el título blanco en AAA sobre la brizna más viva (7,09:1; con 0,62 quedaba en 6,0:1). (c) La selección se compacta: `OpcionGrandeCampo` mide 56 (casilla 36, título 16/700, detalle 13), `OpcionSeleccionableCampo` es de 40 visibles con área táctil de 48 en el cliente (48 visibles y 56 táctiles en el piloto, ADR 0008), los chips de `GrupoOpcionesCampo` no suman espacio entre filas y la hoja de opciones mide 56 por fila en el piloto. (d) Ámbar 60/30/10: lo elegido conserva el green-100 y el borde del acento (30 %) y lleva su marca en ámbar (`MarcaElegidaCampo`, disco ámbar con el ícono en `sobreAmbar`, 7,6:1 en claro y 13,3:1 en oscuro; la casilla de `OpcionGrandeCampo`), junto con contadores, urgentes y pendientes; nunca texto ámbar sobre blanco.
  - 2026-11-30: los `ChoiceChip` y `FilterChip` de Material toman el lenguaje de `OpcionSeleccionableCampo` desde el tema (`AgrocomThemeCampo.chipTema`, forma `BordeChipCampo`): caja de 48 en el cliente y 56 en el piloto con lo visible 8 más bajo (el margen también se toca), superficie con borde de 1,5 en `borde`; elegido, green-100 con borde de 1,5 en el acento, texto y check en `sobreAcentoContenedor` (AAA: 10,4:1 en el oscuro). El check queda verde: lo pinta el chip de Material y no admite la marca ámbar sin tocar las pantallas. El fondo del mapa sin teselas del oscuro pasa a un neutro casi negro `#121614` (entre el fondo y la superficie; pines verde 11,5:1 y ámbar 11,6:1).
