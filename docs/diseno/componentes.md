# Componentes nuevos de `nucleo/ui` — API y ejemplos de uso

Complementa `docs/diseno/sistema-visual.md` (tokens, paleta, tipografía, motion) con la API concreta y un ejemplo de uso de cada componente agregado en la ola de sistema de diseño / íconos / motion. Todo vive en `lib/nucleo/ui/` (o `lib/nucleo/marketplace/ui/` para el mapa) y se importa con el barril `componentes_campo.dart`, salvo donde se indique. Ningún ejemplo usa un color o una medida literal: todos leen de `context.paleta` y de los tokens de `tokens_campo.dart`.

## 1. Esqueletos con forma (`esqueleto_formas_campo.dart` y `esqueleto_variantes_campo.dart`)

Recortes de `EsqueletoCampo` con la silueta exacta del componente que van a reemplazar — la lista no "salta" cuando llegan los datos. `esqueleto_formas_campo.dart` trae una variante por tarjeta y por pantalla (`EsqueletoTarjetaSolicitudCliente`, `EsqueletoTarjetaContrato`, `EsqueletoTarjetaPropiedad`, `EsqueletoTarjetaOfertaCampo`, `EsqueletoFilaAviso`, `EsqueletoBandejaAvisos`, `EsqueletoBurbujasChat`, `EsqueletoDetalleSolicitud`, `EsqueletoSeguimiento`, `EsqueletoPrecioFinal`, `EsqueletoPerfilCuenta`, `EsqueletoGrupoFilasCampo`, `EsqueletoTarjetaDron`, `EsqueletoTarjetaDocumento`, `EsqueletoTarjetaCalificacion`, `EsqueletoTarjetaPersona`, `EsqueletoFiltrosCampo`) con las medidas de los tokens y de las constantes del componente real. Cada una anuncia «Cargando» una sola vez (`EsqueletoPantallaCampo`); varias juntas se envuelven en `EsqueletoColumnaCampo`. Con «reducir movimiento» no hay barrido. `esqueleto_variantes_campo.dart` conserva la fila de lista, el perfil y el mapa.

```dart
// Tarjeta de oferta entrante mientras se decide si ya hay datos.
if (cargando) const EsqueletoTarjetaOfertaCampo() else const TarjetaOfertaCampo(...);

// Fila de una lista (perfil de proveedor, drones del proveedor).
ListView.separated(
  itemCount: 6,
  itemBuilder: (_, __) => const EsqueletoFilaListaCampo(),
  separatorBuilder: (_, __) => const SizedBox(height: EspaciadoCampo.m),
);

// Encabezado de perfil (proveedor, operador elegido).
const EsqueletoPerfilCampo();

// Rectángulo a sangre del mapa mientras no hay lotes ni posición.
const EsqueletoMapaCampo(alto: 220);
```

Úsalas en las dos apps: toda lectura es en línea.

## 2. `ListaPaginadaCampo<T>` (`lista_paginada_campo.dart`)

Lista con paginación por páginas y `pull-to-refresh`, lista para un bloc. El widget no pide datos: recibe el estado y avisa cuándo refrescar o pedir la página siguiente.

```dart
BlocBuilder<OfertasBloc, OfertasEstado>(
  builder: (context, estado) => ListaPaginadaCampo<Oferta>(
    estado: EstadoListaPaginadaCampo(
      items: estado.ofertas,
      cargandoInicial: estado.cargandoInicial,
      cargandoMas: estado.cargandoMas,
      hayMasPaginas: estado.hayMasPaginas,
      errorInicial: estado.errorInicial,
      errorPagina: estado.errorPagina,
      sinRed: estado.sinRed,
    ),
    constructorItem: (context, oferta, indice) => TarjetaOfertaResumen(oferta: oferta),
    onRefrescar: () async => context.read<OfertasBloc>().add(RefrescarOfertas()),
    onCargarMas: () => context.read<OfertasBloc>().add(PedirSiguientePagina()),
  ),
);
```

Estados cubiertos de una sola vez: carga inicial (tres `EsqueletoFilaListaCampo`), vacío, error inicial con reintentar, sin red, página siguiente (esqueleto al pie), error de página (reintentar sin perder lo ya cargado) y fin real ("no hay más resultados"). `esqueletoFila` acepta cualquiera de las variantes de la sección 1 si la fila no es un `ItemListaCampo` genérico.

## 3. Gestor de acciones

### `MenuAccionesCampo` (`menu_acciones_campo.dart`)

Menú ⋯ para el encabezado — agrupa lo secundario en vez de sumar botones sueltos junto al título.

```dart
AppBar(
  title: const Text('Servicio'),
  actions: [
    MenuAccionesCampo(
      acciones: [
        AccionMenuCampo(
          texto: 'Reportar un problema',
          icono: Icons.flag_outlined,
          onElegir: () => abrirReporte(context),
        ),
        AccionMenuCampo(
          texto: 'Cancelar solicitud',
          icono: Icons.cancel_outlined,
          destructiva: true,
          onElegir: puedeCancel ? () => cancelar(context) : null,
        ),
      ],
    ),
  ],
);
```

`AccionMenuCampo.clave` pone una llave al ítem; `MenuAccionesCampo` acepta `colorIcono` (sobre una cabecera verde, `paleta.sobreCabecera`) y `tamanoIcono` (24; 28 en la cabecera del perfil). Los ítems miden 48 en el cliente y 56 en el operador.

### `HojaInferiorCampo` / `mostrarHojaInferiorCampo` (`hoja_inferior_campo.dart`)

Se arrastra para cerrar (lo da `showModalBottomSheet`, `enableDrag` por defecto) y el contenido va dentro de un scroll acotado al 90 % del alto de la pantalla, con el área segura de abajo incluida — con el texto del sistema al 200 %, o un contenido con muchas líneas, la hoja se desplaza en vez de desbordar. `fraccionAltoMaximo` (0,9 por defecto) acota el alto total a otra parte de la pantalla (las hojas del selector de fecha piden 0,5). Con `desplazable: false` la hoja no pone su scroll: el contenido recibe el alto acotado y decide qué se desplaza (un `Flexible` con su propio `SingleChildScrollView`), así un título o una cabecera quedan fijos sobre la lista.

```dart
mostrarHojaInferiorCampo<void>(
  context: context,
  builder: (context) => ConfirmarCierreServicio(servicio: servicio),
);
```

### `mostrarSelectorOpcionesCampo` (`selector_opciones_hoja_campo.dart`)

Selector de una opción en una hoja — reemplaza un diálogo con radios o un menú desplegable largo. Cada fila mide 48 en el cliente y 56 en el operador; la elegida va en 700 con la marca ámbar de lo elegido (`MarcaElegidaCampo`) a la derecha.

```dart
final orden = await mostrarSelectorOpcionesCampo<OrdenOfertas>(
  context: context,
  titulo: 'Ordenar por',
  seleccionado: ordenActual,
  opciones: const [
    OpcionHojaCampo(valor: OrdenOfertas.recomendado, texto: 'Recomendado'),
    OpcionHojaCampo(valor: OrdenOfertas.precio, texto: 'Precio por hectárea'),
    OpcionHojaCampo(valor: OrdenOfertas.calificacion, texto: 'Calificación'),
  ],
);
if (orden != null) context.read<OfertasBloc>().add(CambiarOrden(orden));
```

## 4. Notas y avisos jerarquizados — `ChipNotaCampo` (`chip_nota_campo.dart`)

Cinco tonos (`informacion`, `exito`, `advertencia`, `error`, `soloLectura`), cada uno con su propio ícono — el color nunca es el único portador del estado. Dos formas: `chip` (pastilla compacta en una fila) o `banner` (franja completa, con una acción opcional a la derecha).

```dart
// Chip compacto junto a un dato.
const ChipNotaCampo(texto: 'Aprobado', tipo: TipoNotaCampo.exito);

// Banner con acción — p. ej. sin red al intentar sincronizar.
ChipNotaCampo(
  texto: 'Sin conexión. Los cambios se guardan y se envían solos.',
  tipo: TipoNotaCampo.advertencia,
  variante: VarianteNotaCampo.banner,
);

// Bloqueo de solo lectura — candado, no alarma.
const ChipNotaCampo(
  texto: 'Ya calificaste este servicio.',
  tipo: TipoNotaCampo.soloLectura,
  variante: VarianteNotaCampo.banner,
);
```

`BannerAlertaCampo` sigue existiendo para el caso puntual "sin señal" del encabezado de una pantalla; `ChipNotaCampo` es la pieza general para cualquier otro aviso con jerarquía.

## 5. Transiciones de página (`transiciones_campo.dart`)

```dart
// Maestro → detalle (lista de ofertas → detalle de una oferta).
Navigator.of(context).push(TransicionesCampo.detalle<void>((context) => DetalleOfertaPantalla(oferta)));

// Pantalla completa que se apila (mapa expandido, confirmación de un paso).
Navigator.of(context).push(TransicionesCampo.modal<void>((context) => MapaCompletoPantalla()));
```

Ninguna pantalla construye su propia `PageRouteBuilder`. Las dos respetan "reducir movimiento": con la opción activada, el cambio es un fundido corto en vez de un desplazamiento.

## 6. Mapa con expansión a pantalla completa — `MapaExpandibleCampo` (`lib/nucleo/marketplace/ui/mapa_expandible_campo.dart`)

Envuelve una miniatura de `MapaLote` (no interactiva) con un toque que apila una página con el mapa completo, controles de zoom/recentrado de 48 px y un botón de cerrar. Usa `TransicionesCampo.modal`, no `Hero`: envolver un `FlutterMap` interactivo en `Hero` puede montarlo dos veces durante el vuelo (una para medir, otra para la posición final) y el `MapController` compartido dispara un `setState` en pleno build de la otra instancia — ver la nota del propio archivo.

```dart
MapaExpandibleCampo(
  lotes: [lote],
  seleccionado: lote,
  altoMiniatura: 180,
);
```

No guarda ni muestra ninguna posición del operador (regla de privacidad de ubicación de `CLAUDE.md`).

Una pantalla que ya pinta su propio mapa (a sangre bajo una hoja, como el detalle de la solicitud) abre la misma página grande con `MapaExpandibleCampo.abrir(context, lotes:, seleccionado:, trazado:)` y pone su propio `ControlMapaCampo`.

La miniatura lleva arriba a la derecha un botón visible de 48 («Ver el mapa en pantalla completa», `ControlMapaCampo` con `Icons.open_in_full_rounded`); toda la miniatura también la abre, pero el lector de pantalla anuncia solo el botón. `ControlMapaCampo` (`icono`, `tooltip`, `onPressed`) es el botón redondo de 48 de cualquier control sobre un mapa (el borde de 1 se pinta sin restar del objetivo táctil, que mide 48 entero): cerrar, acercar, alejar, recentrar, abrir a pantalla completa; sin `onPressed` queda apagado (ícono tenue, anunciado como deshabilitado). El zoom de la página grande es `ControlesZoomMapaCampo` dentro de un `AmbitoMapaCampo` (§10). Para un mapa que va acompañado de una lista o un formulario, `MapaConHojaCampo` (§10).

## 7. Íconos del dominio (Material)

No hay íconos propios: cada concepto del dominio usa siempre el mismo ícono de Material redondeado, dron `Icons.flight_rounded`, cultivo `Icons.grass_rounded` y superficie en hectáreas `Icons.crop_square_rounded`. El tamaño sale de `TamanoIconoCampo.chico|estandar|grande|destacado` (`tokens_campo.dart`) y el color, de `PaletaCampo`.

```dart
Icon(
  Icons.flight_rounded,
  size: TamanoIconoCampo.grande,
  color: context.paleta.texto,
);

const DetalleIconoCampo(icono: Icons.crop_square_rounded, texto: '42,5 ha');
```

Junto a un texto que ya lo dice (un detalle de tarjeta, una capacidad de la app) el ícono es decorativo y no lleva `semanticLabel`; solo, sin texto, lleva `tooltip` o `semanticLabel` (`sistema-visual.md` §6).

## 8. Plantilla de notificación — `TarjetaNotificacionCampo` (`tarjeta_notificacion_campo.dart`)

Tarjeta de una notificación en la bandeja dentro de la app, y el vocabulario de estilo (ícono + color) que un canal nativo de `flutter_local_notifications` debería compartir cuando `NotificacionesRemotas` deje de ser un puerto nulo.

```dart
TarjetaNotificacionCampo(
  canal: CanalNotificacionCampo.ofertas,
  titulo: 'Nueva oferta por tu solicitud',
  cuerpo: 'Un operador ofertó Bs 120 por hectárea',
  cuando: formatoRelativo(notificacion.creadaEn),
  leida: notificacion.leida,
  onTap: () => abrirNotificacion(notificacion),
);

// Nombre del canal nativo (Android crea un canal por tipo) — mismo texto
// que ve el usuario dentro de la app:
final nombreCanal = CanalNotificacionCampo.ofertas.nombre(AppLocalizations.of(context));
```

Canales: `nuevas_solicitudes`, `ofertas`, `mensajes`, `cuenta`. `EstiloCanalNotificacionCampo.de(canal)` da el ícono y el color semántico (`PaletaCampo`) de cada uno, para que la bandeja dentro de la app y el canal nativo se vean igual.

## 9. Identidad por app — `EncabezadoDeMarca`, `DistintivoRol`, `ListaDeCapacidades`

`encabezado_de_marca.dart` y `lista_de_capacidades.dart`. Una misma pieza parametrizada por `RolApp` (`operador` o `cliente`) rotula cada app sin selector de rol (ADR 0021).

- `EncabezadoDeMarca(rol:, compacto:, sobreFoto:)`: ícono del rol, wordmark «AgroYa» y debajo el distintivo («Operador» o «Cliente»). Encabeza la portada (con `sobreFoto`), el ingreso y el registro (compacto) del operador. Un lector de pantalla lo anuncia como «AgroYa, app para operadores / clientes».
- `DistintivoRol(rol:, sobreFoto:)`: la píldora con ícono y texto, en el acento ámbar: relleno `ambar` con ícono y texto en `sobreAmbar`; sobre una foto, fondo oscuro translúcido con texto blanco e ícono `ambar` (ADR 0060). En el cliente va bajo el logo en la portada, el ingreso y el registro. Nunca depende solo del color.
- `ListaDeCapacidades(rol:, sobreFoto:)`: «Qué puedes hacer como operador / cliente», cinco renglones con ícono; solo lo que la app hace. En las dos portadas se abre en una hoja inferior: en el operador desde el enlace «Qué puedes hacer como operador» (56 dp, sobre la foto), en el cliente desde «Qué puedes hacer».
- Velos AAA sobre foto (`SobreFotoCampo.veloMarcaAaa`, `veloTextoAaa`, `fundidoAaa`, `opacidadMinimaAaa` = 0,75): todo texto de la portada del operador va sobre un velo de 75 % o más, así el blanco queda en 10,3:1 y el secundario en 8,5:1 aun sobre un píxel blanco de la foto; el fundido (sin texto encima) evita el corte en seco. Lo vigila `test/nucleo/ui/sobre_foto_campo_test.dart`.
- `LienzoAccesoOperador` y `PanelMarcaOperador` (`lib/operador/acceso/presentation/lienzo_acceso_operador.dart`): el marco del ingreso del operador, gemelo de `LienzoAcceso` del cliente (columna de 440 centrada que se desplaza; en iPad horizontal suma el panel con `ImagenesCampo.portadaOperador` y el lema sobre `veloTextoAaa`). Vive en la feature porque `cliente/` y `operador/` no se importan entre sí.

## 10. Catálogo del cliente por niveles (átomo, molécula, organismo)

Las piezas que arman las pantallas del cliente (handoff «AgroYa Cliente»). Son widgets sin estado de negocio: lo que muestran llega por parámetros y el estado vive en el cubit de cada pantalla. Medidas y tono salen de `TemaCampo` y `PaletaCampo`, así el mismo componente se ve como pide cada flavor (el operador conserva su forma). La carpeta `componentes/` no se divide por nivel: la clasificación vive aquí.

**Átomos**

| Componente | Archivo | API |
|---|---|---|
| `BotonPrimarioCampo` | `componentes/boton_primario_campo.dart` | `texto`, `onPressed` (nulo = bloqueado), `icono` a la izquierda, `iconoDespues` a la derecha («Continuar →»), `cargando`, `anchoCompleto`. 56 de alto mínimo. Ámbar con texto grafito, radio y etiqueta de `TemaCampo` (cliente: 18 y 17/800), el CTA del marketplace. Es la única apariencia de acción principal, en las dos apps y en las páginas del Perfil: no hay variante verde ni parámetro `tono`. Uno por pantalla. |
| `IconoBurbujaCampo` | `componentes/icono_burbuja_campo.dart` | `icono`, `tamano` (36). La casilla de `FilaAjusteCampo`: radio 12, fondo `acentoContenedor` (green-100) con el ícono de línea en `sobreAcentoContenedor` (20 de 36, crece en proporción). Nunca ámbar. Decorativa. Canales del código, listas de «Eliminar mi cuenta», contactos, canales de notificación y la hoja que explica un permiso (a 64). |
| `BotonSecundarioCampo` | `componentes/boton_secundario_campo.dart` | `texto`, `onPressed`, `icono`, `anchoCompleto`. Cliente: 48, radio 16, borde 1,5 y texto 15/700 en el acento (green-700), por `TemaCampo.secundarioEnAcento`: en el cliente ninguna acción secundaria va en grafito. Operador: píldora de 56 con el texto principal y borde tenue. `enAcento: true` pone texto y borde en el acento en cualquier flavor (nulo = lo que diga `TemaCampo.secundarioEnAcento`): las acciones secundarias del trabajo del operador (servicio en el lote, preparación) van en verde, 56 de alto. |
| `ContadorCampo` | `componentes/contador_campo.dart` | `valor` (0 = nada; desde 100, «99+»), `tono`: `TonoContador.marca` (green-900) o `.aviso` (ámbar, solo notificaciones). Círculo de 20, mono 12/700, decorativo para el lector de pantalla. |
| `OpcionSeleccionableCampo` | `componentes/opcion_seleccionable_campo.dart` | `etiqueta`, `seleccionada`, `onTap`, `icono` propio, `expandida`, `apilada` (ícono sobre la etiqueta). Compacta: lo visible mide 40 en el cliente y 48 en el operador, y un margen transparente y tocable de 4 arriba y abajo lleva el área táctil a 48 y 56 (`altoTactil`, `altoVisible`, `margenTactil`). Seleccionada = green-100 + borde 1,5 en el acento + su ícono (check si no trae uno) sobre la marca ámbar de lo elegido (`MarcaElegidaCampo`); sin elegir, el ícono propio en el tono secundario, del mismo lado para que la etiqueta no se corra. |
| `BordeChipCampo` y `AgrocomThemeCampo.chipTema` | `nucleo/ui/borde_chip_campo.dart`, `nucleo/ui/tema_campo.dart` | No es un widget: es el `chipTheme` del tema para los `ChoiceChip` y `FilterChip` de Material que usan algunas pantallas (avisos, bandejas, filtros de ofertas, pago). Caja de 48 en el cliente y 56 en el operador (`altoChip`), lo visible 8 más bajo (`margenChip` 4 arriba y abajo, que también se toca), borde de 1,5 elegido o no (`bordeChip`, para que el chip no salte). Superficie con borde `borde`; elegido, green-100 con borde en el acento, texto y check en `sobreAcentoContenedor`. El check queda verde (lo pinta Material). Una pantalla que pasa sus colores los conserva. Para opciones nuevas se usa `GrupoOpcionesCampo`. |
| `MarcaElegidaCampo` | `componentes/marca_elegida_campo.dart` | `icono` (check por defecto), `lado` (22). Disco relleno de `ambar` con el ícono en `sobreAmbar` (7,6:1 en los claros, 13,3:1 en el oscuro): el 10 % de ámbar de una selección, que conserva su green-100 y el borde del acento. Decorativa para el lector (el estado lo anuncia el control). La usan `OpcionSeleccionableCampo`, `FilaSeleccionableCampo` y la hoja de `mostrarSelectorOpcionesCampo`. |
| `ChipEstadoMarketplace` (pastilla de estado) | `lib/nucleo/marketplace/ui/chip_estado_marketplace.dart` | `etiqueta`, `icono` (16), `tono` (`TonoEstado.exito`…`neutro`; `sobreFoto`: blanca con texto green-900, para ir sobre una foto; `marca`: rellena en green-900 con texto blanco, «Propio de Agrocom»; `atencion`: rellena en ámbar con texto grafito, 7,6:1, sin borde, para el contador que pide una acción, como «3 ofertas» en «Mis solicitudes»; una por tarjeta como mucho). 13/700, cápsula. |
| `PresionableCampo` | `componentes/presionable_campo.dart` | `child`, `onTap` (nulo = no reacciona), `color` (por defecto superficie), `forma` (radio 18), `borde`. Superficie tocable con ripple que se encoge a `MovimientoCampo.escalaPresionado` (0,97) en `MovimientoCampo.presion` (120 ms, curva de entrada) mientras se presiona; sigue al resaltado de `InkWell`, así que si el dedo empieza a desplazar una lista vuelve a su tamaño. Con «reducir movimiento» (`MediaQuery.disableAnimations`) no escala. No pone semántica: la declara quien lo usa. Lo usan `TarjetaMiniaturaFotoCampo`, `AccesoRapidoCampo` y las filas y casillas tocables del inicio. |
| `FilaResumenCampo` | `componentes/tarjeta_resumen_campo.dart` | `etiqueta` (secundario, 14/500), `valor` (14/700, a la derecha). Con el texto muy ampliado el valor baja de línea; se lee «etiqueta: valor». |
| `SuperficieFlotanteCampo` | `componentes/controles_mapa_campo.dart` | `child`, `forma` (`OutlinedBorder`, cápsula por omisión). El fondo de un control sobre un mapa a sangre (patrón Apple Maps): `superficieElevada` al 84 % (94 % en el modo campo) con el mapa desenfocado detrás (`ControlFlotanteCampo.desenfoque`, 16), filo de 0,5 (1 en campo) y la sombra de `ElevacionCampo` nivel 2. Clara en claro, oscura en oscuro. |
| `BotonMapaCampo` | `componentes/controles_mapa_campo.dart` | `accion` (`AccionMapaCampo`: `icono`, `tooltip`, `onPressed`, `clave`), `areaToque` (48; el operador pasa 56 o 72). Se ve como un círculo de 44 (`ControlFlotanteCampo.visible`) con el ícono de 22 en el color del texto; responde en todo `areaToque`: el objetivo táctil lo cumple el área invisible alrededor, no el tamaño dibujado. Sin `onPressed`, apagado. |
| `AvatarFoto` | `lib/nucleo/marketplace/ui/avatar_foto.dart` | `iniciales`, `etiqueta`, `url` o `bytes`, `tamano` (48). Sin foto o si falla, iniciales green-900 sobre green-100. |
| `MiniaturaCultivoCampo` | `componentes/miniatura_cultivo_campo.dart` | `cultivo`, `lado` (40). Cuadrado de radio 12: la foto propia del cultivo (`ImagenesCampo.fotoPropiaDeCultivo`: soya, maíz, trigo) o, sin ella, el ícono `cultivo` en `sobreAcentoContenedor` sobre `acentoContenedor`, para no repetir la foto genérica en una lista. Decorativa. La usan la hoja «¿Qué cultivo tiene?» y el campo Cultivo de Agregar propiedad. |
| `ChipCompactoCampo` | `componentes/chip_compacto_campo.dart` | `etiqueta`, `seleccionado`, `alTocar` (nulo = deshabilitado), `icono` (a la izquierda; elegido lo reemplaza el check), `contador` + `etiquetaContador` (cifra ámbar `ContadorCampo` a la derecha, «3 sin leer» para el lector). Lo visible es una píldora de `altoVisible` (36) con texto 13/700; el área táctil, `ladoTactil(context)`: 48 en el cliente, 56 en el operador y 72 en su oscuro de campo, y responde en toda el área, no solo en la píldora. Elegido: green-100, borde 1,5 en el acento, check; sin elegir: superficie y borde `bordeFuerte`. El fondo cambia en 160 ms (inmediato con «reducir movimiento»). Se anuncia como botón seleccionable. Los filtros de Notificaciones (zonas, hectáreas mínimas) y los grupos de «Mis notificaciones» del operador. |
| `FiltroChipCampo` | `componentes/filtro_chip_campo.dart` | `etiqueta`, `seleccionado`, `onTap`, `cifra` (mono 13/700 tras la etiqueta), `alto` (área táctil: 48 en el cliente; el operador pasa 56 o 72). Cápsula visible 12 más baja que el área táctil, relleno lateral 10; elegido: green-100, borde de 1,5 en el acento y texto 14/800 green-900; sin elegir: superficie, borde de la tarjeta y texto 14/600. Sin check, para que tres filtros con su cifra entren en una fila de 360. Se ponen en un `Wrap` (al 200 % pasan de línea). Botón seleccionable para el lector («Activas, 3»). «Mis solicitudes» y «Servicio» del operador. |
| `DatoCifraCampo` | `componentes/cifras_tarjeta_campo.dart` | `etiqueta` (12/600 secundario), `valor` y `unidad` (`CifraCampo`: mono 17/700 con la unidad en 12), `destacado` (el total: mono 20/700). Se leen juntos. Van en un `GrupoStatsCampo` en el pie de una tarjeta de lista. |

**Moléculas**

| Componente | Archivo | API |
|---|---|---|
| `CampoFormularioMarketplace` (campo) | `lib/nucleo/marketplace/ui/campo_formulario_marketplace.dart` | `etiqueta` arriba (14/700), `opcional` añade «(opcional)» en el tono secundario, `validator`, `errorServidor`, `ayuda`, `marcador`, `sufijo` («ha», «km»; visible también con el campo vacío), `cifra` (valor y sufijo en mono), teclado y formateadores. Radio 14, foco en el acento con el grosor de `TemaCampo.bordeFocoCampo` (cliente 1,5). |
| `GrupoOpcionesCampo<T>` | `componentes/grupo_opciones_campo.dart` | `.segmentado(opciones, seleccionado, onSeleccionar)`: una sola, a lo ancho. `.chips(opciones, seleccionados, onCambiar)`: varias, en filas. Opciones `OpcionCampo(valor, etiqueta, icono:)`. Los chips no suman espacio entre filas: el margen táctil de cada casilla ya deja 8 entre lo visible. En el segmentado, si una etiqueta no entra en una fila junto a su ícono (tres opciones en un teléfono de 360 o el texto ampliado), todas apilan el ícono encima para que ninguna palabra se parta («Ninguno \| Algunos \| Muchos»). |
| `IndicadorPasosCampo` | `componentes/indicador_pasos_campo.dart` | `pasos` (etiquetas), `actual` (desde 0), `soloBarras` (sin etiquetas, para el texto muy ampliado). Barras de 6 (acento en los hechos, `ambar` en el actual, borde en los pendientes), etiqueta 12/700 (800 en el actual), «✓» verde en los hechos y un círculo `ambar` con el número en `sobreAmbar` en el actual (ADR 0060); anuncia «Paso N de M: etiqueta». |
| `SelectorCantidadCampo` | `componentes/selector_cantidad_campo.dart` | `valor` (`Decimal?`, «—» sin valor), `onCambio(Decimal)` (nulo = bloqueado), `etiqueta` (la cifra se anuncia como control ajustable: etiqueta, valor, subir y bajar), `etiquetaMenos` y `etiquetaMas` (por defecto «etiqueta: restar / sumar»), `paso` (1), `minimo`, `maximo`, `formato`, `prefijo` («Bs»; la negociación no lo usa: la cifra va sola y «Bs por hectárea» como `unidad`), `unidad` (debajo, 13), `lado` (48 o `ladoPrecio`, 52), `estiloValor` (`cifraMedia` o `cifraHeroe`), `expandido`. Con `editable` la cifra es un campo numérico (`textoInicial`, `onTexto`, `claveCampo`, `formatoEdicion` para reescribirlo tras un toque). Botones sobre `fondo`, radio 14 (48) o 16 (52); con el texto muy ampliado la cifra va sobre los botones. Sirve para aplicaciones (1–3) y para precios por hectárea (publicar; contraofertar, 1j, dentro de una caja de superficie con borde de 1,5 en el acento que pone la hoja). No dibuja caja propia. |
| `TarjetaTotalCampo` | `componentes/tarjeta_total_campo.dart` | `titulo`, `cifra` (ya formateada, mono 36/700), `detalle` (el cálculo, mono 13), `nota` (bajo un divisor en el acento), `claveCifra`. Fondo `cabecera` (green-900), radio 24, texto blanco y secundario `sobreCabeceraSecundario`. Con `liviana: true` (la negociación del operador y la hoja «Contraofertar» del cliente): superficie con el borde de la tarjeta compacta, radio 18, casilla green-100 con el ícono del total, `titulo` 12/700 secundario, la `cifra` sin moneda en mono 26/700 con `moneda` («Bs») delante en Manrope, `detalle` 13 secundario y la `nota` en una línea con ícono de información bajo un divisor tenue. No calcula. |
| `TarjetaPrecioContraparteCampo` | `componentes/tarjeta_precio_contraparte_campo.dart` | `titulo` («Precio del cliente», «Su oferta»), `cifra` (sin moneda), `moneda` («Bs», Manrope delante), `unidad` («/ha», pegada), `detalle` («Total Bs 4.840 · 40 ha»), `icono` (persona para el cliente, dron para el operador), `claveCifra`. La oferta vigente de la otra parte, bien visible en el cuerpo: fondo `ambarContenedor` (el 10 % de acento de la negociación), radio 18, rótulo 14/700 y detalle 13 en `sobreAmbarContenedor`, cifra mono 36/700 en el texto principal (se achica antes que cortarse). Un solo bloque para el lector de pantalla. También el detalle de la solicitud del operador antes de ofertar («Precio del cliente»), con la misma cifra y detalle que la negociación. |
| `IndicadorRondasCampo` | `componentes/indicador_rondas_campo.dart` | `titulo` («Ronda 2 de 5», 17/800), `ronda`, `total` (segmentos), `semantica`, `etiquetaTurno` (con texto: pastilla `ambarContenedor` con el rayo y el segmento de la ronda en ámbar), `nota` (13, bajo la barra: «Es la ronda final…»). La única indicación de ronda y turno de una negociación; la barra va a ancho completo (hechos en el acento, pendientes green-100). Región viva. No decide el turno: lo recibe. |
| `HistorialRondasCampo` | `componentes/historial_rondas_campo.dart` | `rondas` (`RondaHistorialCampo`: `numero`, `autor` (`AutorRonda`), `quien` («Cliente», «Tú», «Operador B»), `precioHa` y `total` sin moneda, `detalle` («Publicado»), `nota` (la justificación), `vigente`). Tarjeta blanca de radio 18 con una fila por ronda a ancho completo y divisores: casilla green-100 de 36 con persona (cliente) o dron (operador), nombre 14/700 con la pastilla ámbar «Vigente» si corresponde, «Ronda N · detalle» 13 secundario; a la derecha «Bs 121/ha» (mono 17/700, «Bs» en Manrope) y «Total Bs 4.840» (mono 13). Desde 1,3 de escala de texto las cifras bajan bajo el nombre. Cada fila se anuncia como un bloque. La usan la negociación del operador y el detalle de una oferta del cliente. |
| `TarjetaResumenCampo` | `componentes/tarjeta_resumen_campo.dart` | `filas` (`FilaResumenCampo`); con `titulo`, un encabezado con la miniatura de `foto` (56, radio 12, decorativa), el título 14/700 y el `subtitulo` en mono 13, separado de las filas por un divisor. Superficie de radio 18 con borde, para repasar antes de confirmar. |
| `OpcionGrandeCampo` | `componentes/opcion_grande_campo.dart` | `icono`, `titulo` 16/700, `detalle` 13/500, `seleccionada`, `onTap` (nulo = deshabilitada). Una de pocas opciones excluyentes que se elige con guantes y necesita una línea de explicación: tarjeta compacta de radio 18 y 56 de alto mínimo (`ObjetivoTactilCampo.guantes`) con la casilla del ícono de 36 (green-100; elegida, en ámbar con el ícono en `sobreAmbar`, el 10 % que resalta lo elegido). Elegida: fondo `acentoContenedor`, borde de 1,5 en el acento, título y detalle en `sobreAcentoContenedor` (AAA en los dos modos del operador) y un check que entra con un fundido de 160 ms. Se encoge al presionarla (`PresionableCampo`); se anuncia «título. detalle» como botón seleccionable de un grupo excluyente. La disponibilidad del operador. |
| `FilaSeleccionableCampo` | `componentes/fila_seleccionable_campo.dart` | `titulo` 14/700, `detalle` mono 13, `icono` en el acento o `foto` (miniatura de 56, radio 12, en lugar del ícono), `seleccionada` (green-100 + borde 1,5 + la marca ámbar `MarcaElegidaCampo`), `onTap` (sin él, informativa), `detalleAlLado`. Radio 18, 56 de alto mínimo; anuncia «título, detalle» y su selección. `miniatura` pone un widget propio del mismo lado en lugar de `foto` (`MiniaturaCultivoCampo`). Elegir propiedad (con la foto de su cultivo), contacto o cultivo. |
| `TarjetaDocumentoMarketplace` | `lib/nucleo/marketplace/ui/tarjeta_documento_marketplace.dart` | `icono` (del tipo de documento, en la casilla green-100 de 36 de `IconoBurbujaCampo`; nunca una foto del documento), `nombre` (`EscalaPaginaCampo.tituloFila`), `etiquetaEstado` + `iconoEstado` + `tonoEstado` (la pastilla `ChipEstadoMarketplace` bajo el nombre), `etiquetaSemantica` («nombre, estado», un bloque para el lector), `vigencia` (línea con el ícono de calendario, secundario), `motivo` (línea con el ícono de información en el color de error), `enCurso` (la casilla muestra el avance del envío, con un fundido de 160 ms), `accion` (a lo ancho al pie, de `ladoTactilDocumentos(context)`: 56, o 72 en el oscuro de campo). Una `TarjetaPaginaCampo`. Sin estado de negocio. Mis documentos y Documentos del operador. |
| `SelectorFechaTresCuadrosCampo` | `componentes/selector_fecha_tres_cuadros_campo.dart` (valor en `fecha_en_cuadros.dart`; calendarios de `date_picker_plus`) | `primerDia`, `ultimoDia` (rango elegible, ambos incluidos), `valor` (`FechaEnCuadros`: año, mes y día, completa o a medias), `alCambiar(FechaEnCuadros)` (solo si cambia algo), `etiqueta` («Fecha deseada»: agrupa los cuadros para el lector y encabeza cada hoja), `hoy` (lo marca el calendario; `null` usa el reloj del dispositivo), `prefijoClave` (claves `<prefijo>-cuadro-anio`, `-mes`, `-dia`) y `claveDia` (clave opcional de cada día del calendario). Una fila «Año \| Mes \| Día» del alto de un campo: cada cuadro es una superficie blanca de radio 14 con borde de 1 y la sombra de tarjeta (`ElevacionCampo` nivel 1), 56 o más de alto; arriba un ícono de 14 y la etiqueta 12/700 en green-700 con un chevron a la derecha, debajo el valor en grafito (año y día en mono 20/700, el mes en 17/800 con su nombre completo si cabe en una línea o abreviado, «Sept»); sin elegir, «—» tenue. Mientras su hoja está abierta, el cuadro lleva borde de 2 en el acento (160 ms, inmediato con «reducir movimiento»). Tocar un cuadro abre una hoja modal (`mostrarHojaInferiorCampo` con su asa, `desplazable: false`) de 50 % de la pantalla como mucho, con «Fecha deseada» 12/700 en green-700 y el título 17/800 («Elige el año», «Elige el mes», «Elige el día») fijos arriba y debajo el calendario de `date_picker_plus` con scroll si no cabe, desplazado al abrir hasta el día o el mes elegido (o el primero elegible): **Año** abre `YearsPicker` (una sola fila con los años del rango, sin cabecera cuando caben en una página de 12), **Mes** abre `MonthPicker` del año a la vista (3×4, con cabecera «2026» y flechas para cambiar de año) y **Día** abre `DaysPicker` del mes a la vista (cabecera «noviembre de 2026» con flechas, L…D con la semana desde el lunes, filas de 44 o más). `minDate`/`maxDate` son el rango, `currentDate` es `hoy`. Tematizado solo con tokens (`temaCalendarioCampo`): cabecera Manrope 17/700 en grafito y flechas de 44 con borde y radio 12 en green-700; días de la semana 12/700 secundarios; cifras en JetBrains Mono 16 (años 17) y meses en Manrope 15/700; elegido relleno green-700 con el texto blanco en 800; hoy con anillo de 1,5 en green-700; fuera del rango en `bordeFuerte`, sin reacción; casillas de radio 12 con 3 de aire y tinta green-100. Elegir cierra la hoja. Sin año ni mes elegidos, las hojas de mes y de día abren en el del primer día elegible, y elegir un día completa los tres cuadros. Coherencia (`FechaEnCuadros.conAnio`/`conMes`): al cambiar el año o el mes de una fecha completa se conserva el día si existe (si no, el último del mes: 31 de enero → 28 de febrero) y, si cae fuera del rango, se acerca al primer o al último día elegible; el valor que cambia entra con un fundido de 160 ms. Cada cuadro es un botón «Año, 2027. Cambiar» (o «Día, sin elegir. Elegir»); cada día del calendario se anuncia como lo arma el paquete con `intl` («8, lunes, 8 de febrero de 2027») y cada mes como «febrero de 2027». Desde 1,3× de texto los cuadros se apilan a todo el ancho; el calendario escala su texto hasta 1,6× (`escalaMaximaCalendario`: siete columnas de cifras no caben al 200 %) y su cabecera admite dos líneas. No guarda estado de negocio: lo elegido, incluso a medias, vive en el cubit de la feature. Fecha deseada y fecha límite de «Publicar solicitud». |
| `AccesoRapidoCampo` | `componentes/acceso_rapido_campo.dart` | `icono` (casilla de 36 green-100), `etiqueta` 14/700, `contador` (esquina superior derecha), `tonoContador` (`TonoContador.marca` por omisión; `.aviso`, ámbar, si lo que espera pide una respuesta: las calificaciones pendientes del inicio), `onTap`, `apilado` (etiqueta bajo el ícono cuando la casilla mide menos de `anchoEnFila`, 220). Navega a un destino que ya existe. Se encoge al presionarlo (`PresionableCampo`). |
| `BotonIconoAmbarCampo` | `componentes/boton_icono_ambar_campo.dart` | `icono`, `etiqueta`, `onPressed`, `lado` (48 por defecto; 56, `ObjetivoTactilCampo.guantes`, en el «+» de Mis drones del operador). Átomo: círculo ámbar de 48 con el ícono en `sobreAmbar`; la acción de agregar de la cabecera de una página (`PaginaPerfilCampo.acciones`), como el «+» de Mis cultivos y el de Mis drones. Va en la cabecera, no como botón flotante. |
| `BotonIconoContadorCampo` | `componentes/boton_icono_contador_campo.dart` | `icono`, `etiqueta`, `onPressed`, `contador`, `tono` (por defecto ámbar). Círculo de 48 en superficie: la campana del inicio. |
| `TarjetaFotoProgresoCampo` | `componentes/tarjeta_foto_progreso_campo.dart` | `foto` (asset o URL), `pastilla`, `titulo` 17/800, `descripcion`, `cifra` mono 17/700, `progreso` (0–1, solo dibujo), `etiquetaProgreso`, `detalle` mono 13, `accion` + `onAccion`, `alto` (290, mínimo). Radio 26 y tarjeta blanca inferior de radio 18. No calcula: las cifras llegan armadas. |
| `TarjetaFotoEstadoCampo` (+ `DetalleIconoCampo`) | `componentes/tarjeta_foto_estado_campo.dart` | `foto` (asset o URL, decorativa), `titulo` 17/800, `dato` mono 13, `detalles` (`DetalleIconoCampo(texto, icono o iconoAgrocom)`: lugar, cultivo, superficie, operador, con su ícono de 16 en 13/500 secundario, en un `Wrap`), `estado` (normalmente un `ChipEstadoMarketplace`, bajo el título), `pie` (bajo un divisor: cifras, avance, vencimiento), `resaltada` (borde de 2 en ámbar: le toca responder; el `estado` lo dice también con texto), `onTap` (chevron, se encoge con `PresionableCampo`, botón para el lector), `etiquetaSemantica` (sin ella: título, dato y detalles). Superficie de radio 18 con borde, relleno 12, foto de 72 radio 14. Sin estado de negocio. La tarjeta de las listas de lo propio: «Mis ofertas» y «Servicio» del operador y «Mis solicitudes» del cliente. |
| `AvanceHectareasCampo` | `componentes/cifras_tarjeta_campo.dart` | `hecho` («52», mono 17/700), `deTotal` («de 85,5 ha», mono 13 secundario), `porcentaje` («61», en el acento con el «%» pegado: `CifraCampo(unidadPegada: true)`), `fraccion` (solo dibuja), `etiquetaSemantica`. La barra (`BarraProgresoCampo`) debajo; con el texto desde 1,3 el porcentaje baja bajo las hectáreas. Se anuncia como un bloque. |
| `BarrasMesCampo` (+ `BarraMesCampo`) | `componentes/barras_mes_campo.dart` | `meses` (`BarraMesCampo(etiqueta, valor Decimal, texto)`), `etiquetaSemantica`, `sobreCabecera`, `altoBarra` (40). Gráfico bajo sin librería: el valor de cada mes en mono 12/700 sobre su barra de 18 de ancho y el mes en 12/600 debajo; un mes en cero es una raya de base sin cifra. El mes actual va destacado: ámbar sobre la cabecera (5,8:1 contra green-900), green-900 sobre una superficie; los demás en el verde secundario de la cabecera o en el acento. Con el texto muy ampliado los rótulos se achican para caber; el dato completo lo da la semántica. La proporción sale del `Decimal` y solo se pasa a `double` para dibujar. «Mis solicitudes» y «Hectáreas y zonas» del operador. |
| `ResumenHectareasCampo` | `componentes/resumen_hectareas_campo.dart` | `etiqueta` (12/600), `cifra` y `unidad` (mono 26/700 con «ha» en 12), `detalle` (13/500), `grafico` (opcional, a la derecha). Para el pie de `CabeceraVerdeCampo`, en sus colores. Con el texto desde 1,3 o menos de 280 de ancho, el gráfico baja bajo la cifra. «Mis solicitudes» (con `BarrasMesCampo`) y «Servicio» del operador (sin gráfico). |
| `TarjetaMiniaturaFotoCampo` | `componentes/tarjeta_miniatura_foto_campo.dart` | `foto`, `titulo` 14/700 (sin corte: con texto grande la tarjeta crece en alto), `dato` mono 12, `onTap` (sin él, informativa; con él se encoge al presionarla). Foto de 72 con radio 12 dentro de una tarjeta de radio 18. `anchoEnCarrusel` (136) es su ancho en el carrusel «Mis campos». |
| `CabeceraVerdeCampo` | `componentes/cabecera_verde_campo.dart` | `titulo`, `subtitulo` mono 13, `dato` a la derecha (solo: mono 13; con `etiquetaDato` encima: mono 16/700) y `datoSemantico` para el lector, `alVolver` (con él, flecha de 48 y título 20/800; sin él, raíz de pestaña con título 24/800) y `etiquetaVolver`, `pie` (un segmentado), `bajoBarraEstado` (por defecto; suma el margen del sistema e íconos claros), `ladoVolver` (48 por defecto; el operador pasa 56 por los guantes). Banda en `paleta.cabecera` con radio 32 solo abajo; desde 1,3× de texto el dato baja bajo el título. `conPasto` (falso por defecto): la banda lleva la textura de pasto de la cabecera del perfil (`FondoPastoCampo`) bajo un velo de `paleta.cabecera` que va de 0,36 arriba (`opacidadVeloPastoArriba`) a 0,45 abajo (`opacidadVeloPastoAbajo`), con las mismas esquinas y medidas; es la cabecera de las páginas de información (la activa `PaginaPerfilCampo`). En el oscuro (las dos apps) el pasto también se ve, bajo un velo más denso de 0,80 arriba (`opacidadVeloPastoOscuroArriba`) a 0,85 abajo (`opacidadVeloPastoOscuroAbajo`): el mínimo que deja el título blanco en 7:1 o más sobre la brizna más viva (7,09:1). Propiedades (1d), Comparar ofertas (1i) y, en el operador, con pasto: Mis ofertas, Servicio, el servicio en el lote, la preparación del equipo, el chat con el cliente (el lote en una pastilla `TonoEstado.sobreFoto` en `pie`) y el error sin red del detalle de la solicitud. |
| `TarjetaFotoFilaCampo` | `componentes/tarjeta_foto_fila_campo.dart` | `foto` (asset o URL), `titulo` 17/800, `dato` mono 13, `nota` + `notaIcono` + `notaTono` (`TonoNotaCampo.marca` o `.aviso`, en el texto de advertencia), `onTap` (pone el chevron), `seleccionada` (fondo `acentoContenedor`, borde de 1,5 en el acento y check en lugar del chevron; se anuncia seleccionada). Radio 18, relleno 8, foto de 84 con radio 14. |
| `FilaAjusteCampo` / `GrupoFilasCampo` | `componentes/fila_accion_campo.dart` | Fila: `icono` (casilla de 36, radio 12, en `acentoContenedor` con el ícono de línea en `sobreAcentoContenedor`), `titulo` (`EscalaPaginaCampo.tituloFila`, 14/700), `detalle` (`EscalaPaginaCampo.secundario`, 14/500), `alToque` (nulo = informativa: sin chevron ni rol de botón), `trailing` (en lugar del chevron), `accionRequerida` (un requisito de «Qué falta»: la casilla pasa a `ambarContenedor` con el ícono en `sobreAmbarContenedor`, ADR 0060), `destructiva` (ícono y título en el color de error, casilla `errorContenedor`), `clave`. Se encoge al presionarla (`PresionableCampo`), 48 de alto mínimo en el cliente y 56 en el operador; anuncia «título. detalle». Grupo: `titulo` (`EscalaPaginaCampo.rotuloGrupo`, 12/700 en el tono secundario, encabezado para el lector) y `filas` en una sola superficie de radio 8 con borde de 1 px (`bordeTarjeta`) con divisores que arrancan tras la casilla. Todas las filas del perfil. |
| `CampoSelectorCampo` | `componentes/campo_selector_campo.dart` | `etiqueta`, `valor`, `marcador`, `error`, `opcional`, `onTap` (nulo = deshabilitado; normalmente abre `mostrarSelectorOpcionesCampo`). Misma forma y alto (56) que `CampoFormularioMarketplace`, con el ícono de desplegar. `miniatura`: imagen del valor elegido a su izquierda (el cultivo, 32). En la hoja, `OpcionHojaCampo(miniatura:)` hace que `mostrarSelectorOpcionesCampo` pinte cada opción como `FilaSeleccionableCampo` con su miniatura de 56. |
| `BuscadorLugarCampo` | `componentes/buscador_lugar_campo.dart` | `texto`, `marcador`, `etiqueta` (lector de pantalla), `etiquetaLimpiar`, `alCambiar`, `alElegir(int)`, `resultados` (`ResultadoBuscadorCampo(titulo, detalle, icono)`), `aviso` + `ayudaAviso` (sin resultados o fallo), `etiquetaResultados` (región viva: «3 lugares encontrados»), `alLimpiar`, `sobreMapa` (sombra de nivel 1). Campo de 48 o más (radio del tema, borde 1 y foco en el acento) con lupa y «Borrar la búsqueda» de 48 (su lugar queda reservado aunque esté vacío). Con foco, la lista flota bajo el campo en la capa superior (`OverlayPortal`), con su ancho, radio 18, filas de 56 (nombre 14/700, detalle 13 secundario) y se acorta para no quedar bajo el teclado. «Buscar» en el teclado elige el primero. No busca: los resultados llegan armados. |
| `BuscadorLugaresMapaCampo` | `lib/nucleo/ubicacion/presentation/buscador_lugares_mapa_campo.dart` | `buscador` (`BuscadorLugares`; por defecto `BuscadorLugaresAsset.compartido`, el índice de GeoNames en `assets/datos/lugares_bolivia.json`), `sobreMapa`, `alElegir`. `BuscadorLugarCampo` con su `BuscadorLugaresCubit`: búsqueda sin tildes ni mayúsculas, por comienzo de palabra, desde 2 letras, hasta 8 (primero lo que empieza con el texto; luego provincia, localidad, municipio y población). Al elegir centra el mapa del `AmbitoMapaCampo` más cercano (`zoomDe`: provincia 9, municipio 11, localidad 13). Sin red ni ubicación del dispositivo. |
| `AmbitoMapaCampo` / `ControlesZoomMapaCampo` | `lib/nucleo/marketplace/ui/ambito_mapa_campo.dart` | Ámbito que crea el `MapController` del mapa de adentro (`MapaPuntosCampo`, `MapaPuntoCentralCampo` y `MapaLote` lo toman si no traen uno) y lo expone (`AmbitoMapaCampo.de(context)`: `acercar`, `alejar`, `irA(punto, zoom)`, `zoom`). Zoom entre `zoomMinimo` (5) y `zoomMaximo` (18), también para el pellizco. `ControlesZoomMapaCampo(direccion)`: «Acercar el mapa» y «Alejar el mapa», `ControlMapaCampo` de 48, apagados en el límite; el cambio dura 160 ms y con «reducir movimiento» es un salto. Lo usan `MapaConHojaCampo`, la página grande de `MapaExpandibleCampo` y el mapa de Agregar propiedad. |
| `MapaPuntosCampo` | `lib/cliente/propiedades/presentation/mapa_puntos_campo.dart` | `puntos` (`PuntoMapaCampo(id, punto, etiqueta)`), `etiqueta` del mapa, `seleccionado`, `alTocar`, `interactivo`, `relleno` (margen del encuadre; un mapa a sangre lo agranda arriba y a la derecha para que los pines no queden bajo la barra de estado ni bajo los controles). Un pin por lugar (cada propiedad es un punto), encuadre de todos; el elegido más grande en el acento y centrado. Si se pinta sin puntos (mientras cargan), los encuadra cuando llegan. |
| `GrupoBotonesMapaCampo` | `componentes/controles_mapa_campo.dart` | `acciones` (`AccionMapaCampo`), `areaToque`. Varias acciones en una sola cápsula vertical translúcida de 44 de ancho con un filo entre ellas, como «capas» y «mi ubicación» de Apple Maps; cada una responde en un cuadrado de `areaToque`. Con una sola acción es un `BotonMapaCampo`. |
| `MapaPuntoCentralCampo` | `lib/cliente/propiedades/presentation/mapa_punto_central_campo.dart` | `inicial`, `etiqueta`, `marcado` (punto elegido; sin él no hay marcador), `alMarcar` (tocar el mapa; nulo = solo vista), `alMover` (centro nuevo en cada movimiento), `zoomInicial`. Tocar coloca o mueve el marcador ámbar de la propiedad (`paleta.ambar`, ADR 0060); con el lector de pantalla, la acción «Marcar el centro del mapa» marca el centro. No pide la ubicación del dispositivo. |

**Organismos**

| Componente | Archivo | API |
|---|---|---|
| `BarraInferiorCampo` / `NavegacionAdaptativaCampo` | `componentes/barra_inferior_campo.dart`, `navegacion_adaptativa_campo.dart` | `destinos` (`DestinoCampo`), `indice`, `onSeleccionar`. Activo: píldora `navegacionActiva` (cliente green-900, 64×30) con ícono relleno `sobreNavegacionActiva` y una línea `ambar` de 16×3 al pie de la píldora (el acento, ADR 0060); en iPad, riel lateral. |
| Secciones del inicio del cliente | `lib/cliente/inicio/presentation/inicio_cliente_pantalla.dart` | Franja de la barra de estado, saludo, tarjeta destacada, carrusel «Mis campos» (con su física de detención por tarjeta y la casilla «Ver todas»), rejilla de accesos, «Recientes» y pie con la acción principal; privadas de la pantalla. |
| Propiedades y Agregar propiedad | `lib/cliente/propiedades/presentation/propiedades_pantalla.dart`, `lib/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart` | Mapa a sangre con la lista en la hoja (`MapaConHojaCampo` compacto, en la pestaña y a pantalla completa), resumen «N · ha», esqueleto y falla dentro de la hoja, mapa con coordenadas, punto elegido y formulario en la hoja del mapa a pantalla completa, tipo de terreno y pie con la acción; privadas de cada pantalla. |
| `MapaConHojaCampo` | `lib/nucleo/marketplace/ui/mapa_con_hoja_campo.dart` | `mapa` (cualquier mapa: `MapaPuntosCampo`, `MapaPuntoCentralCampo`, `MapaLote`), `titulo` del encabezado de la hoja (17/800, siempre visible), `hoja` (lista de widgets bajo el encabezado), `controlador` (`ControladorMapaConHojaCampo`: `posicion`, `irA(PosicionHojaCampo)`, `mostrar(GlobalKey)` sube la hoja a media si estaba contraída y desplaza la lista hasta ese widget), `inicial` (`PosicionHojaCampo.media` por defecto), `conMinima` (también la altura mínima con el asa y el título; por defecto sí), `alCerrar` («Cerrar el mapa» arriba a la izquierda), `acciones` (`ControlMapaCampo` arriba a la derecha), `pie` (anclado debajo de la hoja en cualquier altura: la acción principal), `conZoom` (por defecto sí: «Acercar el mapa» y «Alejar el mapa» bajo las acciones), `buscador` (p. ej. `BuscadorLugaresMapaCampo`: arriba, junto a «Cerrar el mapa», y las acciones y el zoom bajan a su derecha). Envuelve el mapa en un `AmbitoMapaCampo`. `MapaConHojaCampo.abrir(context, builder)` lo apila a pantalla completa con `TransicionesCampo.modal`. Hoja no modal de dos alturas, media pantalla (0,5) y página completa (1,0), sobre `DraggableScrollableSheet` con `snap`: se suelta en la más cercana con la física del gesto; con «reducir movimiento» es un salto. Fondo `bg`, radio superior 32 que se cierra al llegar arriba (y entonces el encabezado baja bajo la barra de estado), asa de 44×5. El mapa ocupa lo que la hoja deja libre hasta media pantalla, así su centro (y un pin central) queda a la vista. Sin gesto: el botón del encabezado («Ver a pantalla completa» / «Ver el mapa») y las acciones subir y bajar del asa, que anuncia su altura («A media pantalla», «A pantalla completa», «Contraída»). El contenido se arma entero (no en diferido): para listas cortas y formularios. Sin estado de negocio. `compacto` (falso por omisión) lo lleva al patrón de Apple Maps: controles `BotonMapaCampo` chicos y translúcidos con el área de toque de `ladoControles`, las acciones de la derecha en una sola cápsula (`grupo`, lista de `AccionMapaCampo`), sin +/− salvo con navegación accesible del sistema (`MediaQuery.accessibleNavigation`: entonces van al final de la misma cápsula), hoja translúcida con desenfoque (opaca en el modo campo) y título 20/800. `controlador.mapa` da el mapa del ámbito para que una acción del grupo mueva la cámara («Usar mi ubicación»). Lo usan Propiedades (compacto, tres alturas), Agregar propiedad a pantalla completa y el paso 1 de «Publicar solicitud» a pantalla completa (`MapaPropiedadesSolicitud`, con `MapaPuntosCampo` y una `TarjetaFotoFilaCampo` por propiedad en la hoja: el pin resalta y desplaza hasta su fila, la fila elige en `SolicitarCubit` y vuelve). |
| `TarjetaOfertaCampo` | `componentes/tarjeta_oferta_campo.dart` | `letra` (círculo de 44 green-100, nunca una foto), `titulo`, `calificacion` + `cantidadCalificaciones` (o `textoSinCalificacion`), `dron`, `pastillas`, `precio` + `unidadPrecio` (mono 26/700), `etiquetaTotal` + `total`, `expandida`, `alExpandir`, `textoVerOferta` + `claveVerOferta`, `contenido` (detalle y acciones, desplegada), `etiquetaSemantica`. Plegada muestra «Ver oferta» y toda la tarjeta despliega; el cambio de alto se anima y respeta «reducir movimiento». Qué tarjeta está desplegada lo decide la pantalla. |
| `CabeceraPerfilCampo` / `InsigniaCabeceraCampo` | `componentes/cabecera_perfil_campo.dart` | `avatar`, `nombre`, `detalle`, `extra` (estrellas), `accion` (menú ⋮), `insignia`, `imagen` (foto a sangre) y `alineacionImagen`. La cabecera de los dos perfiles. En el operador, `opacidadVeloOperador` (0,94) desde `paradaVeloOperador` (45 % del alto), el detalle en blanco pleno y la insignia no intensa sobre la cabecera sólida: texto blanco AAA aun sobre el verde más vivo del pasto o un píxel blanco de la foto (lo mide `perfil_ux_test.dart`). |
| `CifrasPerfilCampo` | `componentes/cifras_perfil_campo.dart` | `cifras` (valor y etiqueta). Una superficie blanca de radio 8 con borde de 1 px (`bordeTarjeta`), columnas iguales; al 200 % una columna. |
| `MenuConfiguracionCampo` | `lib/nucleo/ui/ajustes/menu_configuracion_campo.dart` | Sin parámetros. El menú ⋮ de la cabecera del perfil, sobre `MenuAccionesCampo` (`perfil-menu`, puntos de 28 en `sobreCabecera`): Apariencia, Notificaciones (canales) y Acerca de la app (nombre, versión, licencias); sin huella o rostro ni atajo a los permisos (ADR 0052). Solo configuración de la app; lo de la cuenta va en la página del perfil. `claves` lista las llaves de cada entrada. |
| `PaginaPerfilCampo` (plantilla de las páginas del perfil) | `componentes/pagina_perfil_campo.dart` | `titulo`, `cuerpo` (normalmente un `ListView` con `PaginaPerfilCampo.relleno`, 16), `pie` (la acción principal, anclada en la zona del pulgar sobre el área segura; sin acción principal no hay pie), `acciones` (botones a la derecha del título, como el `BotonIconoAmbarCampo` de Mis drones), `conVolver` (falso en una puerta de la app), `etiquetaVolver`. En los dos flavors (ADR 0029): `CabeceraVerdeCampo` con `conPasto` (la banda de pasto de la cabecera del perfil), flecha y título 20/800 sobre el fondo `bg` (sin volver, raíz con título 24/800); cuerpo con tarjetas blancas con borde de 1 px (`bordeTarjeta`). En claro (los dos flavors), el título blanco sobre el verde más vivo del pasto bajo el velo de arriba queda en 4,55:1 o más (peor caso, el verde hierba del claro del operador; 5,4:1 en el claro del cliente). En el oscuro (las dos apps) el pasto va bajo el velo denso de `#24562F` (0,80 a 0,85) y el título blanco queda en 7,09:1 o más (AAA). Los botones, íconos, casillas green-100 y la selección no cambian. `escalaTitulo` baja la escala del título solo si su palabra más larga no entra en la banda (texto muy ampliado), para que ninguna palabra se parta. Cuerpo y pie centrados a 560 en tableta. Piezas: `CuerpoConPieCampo` (cuerpo + pie, para una página que cambia de paso y de acción), `TarjetaPaginaCampo` (superficie de radio 8 con borde de 1 px), `TituloSeccionPaginaCampo` (título 17/800 + detalle en cuerpo), `EstadoFinalPaginaCampo` (círculo green-100 de 96 con el ícono, título 20/800 de región viva y detalle; contraseña cambiada, solicitud enviada, cuenta conservada o en eliminación) y `EscalaPaginaCampo`, la escala tipográfica única de estas páginas: `tituloEstado` 20/800, `tituloSeccion` 17/800, `rotuloGrupo` 12/700 secundario, `tituloFila` 14/700, `secundario` 14/500 secundario, `cuerpo` 15/500 en el tono suave (todos de `TipografiaCampo`, sin `textTheme`). La usan Datos personales y «Solicitar un cambio», las dos «Cambiar contraseña», Contactos de referencia (y su hoja), Calificaciones, Eliminar mi cuenta y la cuenta en eliminación, Apariencia y Canales de notificación y, en el operador, Disponibilidad, Mis drones, Estado de tu cuenta, Mis documentos (con la hoja del vencimiento), Documentos y Hectáreas y zonas. `test/nucleo/ui/perfil_paginas_simetria_test.dart` vigila que cada una use la plantilla, la escala y el tono, que ninguna pinte ámbar, que la cabecera lleve el pasto (también en el oscuro) y el contraste del título sobre el pasto (AA en claro, AAA en oscuro). |
| `BloqueLegalRegistro` / `mostrarDocumentoLegal` / `validarCorreoRespaldo` | `lib/nucleo/legal/presentation/bloque_legal_registro.dart` | El paso legal del registro de las dos apps. `estado` (`EstadoLegal` de `LegalCubit`: carga con dos esqueletos, sin red con aviso ámbar y «Reintentar», error con aviso de error y «Reintentar», lista), `mayorDeEdad`, `aceptaLegal` y sus `alCambiar…`, `alReintentar`, `mostrarFaltantes` (marca con ícono y texto las casillas sin marcar), `errorMayorDeEdad`/`errorLegal` (los `422`), `habilitado`, `titulo` opcional (el operador lo usa; el cliente pone su encabezado de bloque). Casillas compactas (la de Material en `acento`, borde `bordeFuerte`, en error `error`) con el área táctil de toda la fila: 48 dp en el cliente, 56 en el operador (según `TemaCampo.flavor`). Los enlaces «Leer los Términos» y «Leer la Política de privacidad» abren `mostrarDocumentoLegal`: hoja con la versión en mono, la dirección seleccionable y «Copiar la dirección». Con `cambiaron` muestra «Los términos cambiaron, revísalos y acéptalos de nuevo.» hasta que se marca de nuevo. No lee el bloc: el estado de las casillas vive en el formulario de cada app. |
| Secciones de cuenta del perfil | `lib/nucleo/cuenta/presentation/secciones_cuenta_perfil.dart` | `SeccionesCuentaPerfil.filasMiCuenta(context)` (datos personales y teléfono; cada una solo si la app compuso su repositorio), `FilaTelefonoPerfil` (lee el estado del servidor; confirma con código; error y sin red con reintento), `GrupoPrivacidadPerfil(alCerrarSesion)` (eliminar mi cuenta) y `BotonCerrarSesionPerfil(alSalir)` (fila al pie con diálogo de confirmación). Las comparten los perfiles del cliente y del operador. |
| Pasos de «Publicar solicitud» y su confirmación | `lib/cliente/solicitar/presentation/solicitar_pantalla.dart`, `pasos_solicitud.dart`, `confirmacion_publicada.dart` | Banda de pasto (`FondoPastoCampo` bajo el velo de `CabeceraVerdeCampo`, radio 32 abajo) con la flecha desde el paso 2, el título y la ✕ en una fila y «N de 4» debajo del título; `IndicadorPasosCampo` bajo la banda; los cuatro pasos (la propiedad con la foto de su cultivo arriba de los pasos 2 y 3 y en el encabezado del resumen del 4; el total en `TarjetaTotalCampo(liviana: true)`) y la confirmación (la foto a sangre arriba con radio 32 abajo, el check green-100 junto al título y lo publicado en una tarjeta blanca sobre el fondo claro); bloques privados de la pantalla. |
| `CabeceraPaginaCliente` + `PastillaCabecera` | `lib/cliente/comun/presentation/cabecera_pagina_cliente.dart` | `titulo`, `pastillas` (`PastillaCabecera(etiqueta, icono:, atencion:, clave:)`), `alVolver` (por omisión, volver si hay a dónde), `etiquetaVolver`, `acciones`. La cabecera de las páginas del cliente que se abren sobre la navegación: `CabeceraVerdeCampo(conPasto: true)` con solo el título y, debajo, alineadas con él, las pastillas (`ChipEstadoMarketplace` `sobreFoto`, o `atencion` en ámbar si piden respuesta). Baja la escala del título como `PaginaPerfilCampo.escalaTitulo` para que ninguna palabra se parta. Detalle (al cargar), Ofertas, perfil del operador, Seguimiento, chat, precio final, Calificar y Reportar un problema. |

**Regla de color de las páginas del perfil (60/30/10).** Lo que se abre desde el Perfil y su menú ⋮ no queda «todo blanco»: el verde es el 30 % (cabecera verde, casillas green-100 de los íconos, selección en green-100 con borde del acento, botón principal ámbar y secundarios en green-700). El ámbar queda para el 10 % puntual: las estrellas doradas de Calificaciones, un aviso semántico (`AvisoMarketplace` de alerta, con ícono y texto) y, en los documentos del operador, la pastilla «Por vencer» (lo que falta va neutro, no ámbar); ningún botón de estas páginas es ámbar. Los CTA ámbar del marketplace (publicar, continuar, aceptar una oferta) no cambian. Lo irreversible (eliminar la cuenta, cerrar sesión) sigue en el tono de error (`BotonDestructivoCuenta`, fila destructiva).

**Estrellas del cliente.** `paleta.estrella` del claro del cliente es un dorado vivo (`#F2B01E`, distinto del ámbar de los botones `#F5A524`); las vacías van en contorno del mismo dorado (`CalificacionCampo` con `color`). Sobre blanco mide ≈ 1,9:1: no se le exige el 3:1 de objeto gráfico (WCAG 1.4.11) porque la estrella no porta la calificación, la dicen la cifra («4,5») y la semántica («Calificación: 4 de 5»). El claro del operador conserva el ocre `#B87A00` (3,6:1) y el oscuro, el oro del gradiente.

Todas las pantallas del cliente usan `BotonPrimarioCampo` y `BotonSecundarioCampo` para sus acciones y `BarraProgresoCampo` (`componentes/barra_progreso_campo.dart`: `fraccion`, `etiqueta` para el lector de pantalla, `alto`; en los dos flavors, pista en el borde de la paleta con relleno en el acento legible, y se desliza al valor nuevo salvo con «reducir movimiento») para el avance del servicio.

### Mercado del operador con el catálogo del cliente (ADR 0029, fase 1)

El inicio (mercado de solicitudes), el detalle de una solicitud y la negociación del operador usan las piezas de arriba con las medidas del operador. Lo que se sumó al catálogo es aditivo: parámetros opcionales cuyo valor por omisión deja al cliente igual.

| Pieza | Qué se sumó | Para qué |
|---|---|---|
| `BotonSecundarioCampo` | `enAcento` (nulo = lo que diga `TemaCampo.secundarioEnAcento`) | Las acciones secundarias del mercado del operador en verde (texto `acentoTexto`, borde de 1,5 en el acento) sin tocar el secundario neutro del resto del operador. |
| `CabeceraVerdeCampo` | `acciones` (botones a la derecha de la fila del título; la fila se centra) y `ladoVolver` (48 por omisión) | La campana del inicio del operador; la flecha de volver de 56/72. |
| `TarjetaFotoFilaCampo` | `insignias` (pastillas bajo la nota, en un `Wrap`) y `etiquetaSemantica` | «Urgente», «Vence hoy», «Ofertaste» o «Cerrada» en la tarjeta de una solicitud. En el oscuro, la nota en tono de marca va en `acentoTexto`. |
| `ControlMapaCampo` | `lado` (48 por omisión) y `sombra` (falso por omisión: sombra suave de `ElevacionCampo` nivel 2) | Controles del mapa de 56/72; con sombra, para leerse sobre el mapa a sangre del inicio. |
| `ControlesZoomMapaCampo` | `lado` y `sombra` | Ídem para acercar y alejar; el inicio los pone en horizontal (− +) junto a «Usar mi ubicación». |
| `MapaConHojaCampo` | `ladoControles` (48 por omisión), `superior` (una fila propia arriba, en el lugar del buscador, junto a «Cerrar el mapa»; las acciones bajan a su derecha) y `sombraControles` (sombra suave en «Cerrar el mapa» y el zoom). El `pie` ahora puede aparecer y desaparecer: la estructura es siempre la misma (el mapa y la hoja no se recrean) y entra cambiando de alto en 160 ms, de golpe con «reducir movimiento». | «Cerrar el mapa», el zoom y el botón del encabezado de la hoja del lado táctil del operador. En el inicio del operador (`compacto: true`): la pastilla de disponibilidad (44 visibles, translúcida) y la campana (círculo de 44 con el contador ámbar) en `superior`, pantalla completa y «Usar mi ubicación» en una sola cápsula (`grupo`), la hoja de tres alturas (mínima, media y completa) y «Ver y ofertar» como `pie` solo con una solicitud elegida. La búsqueda es una cápsula rellena en `superficie2` y los filtros, chips de 32 con el toque en todo el alto de 56/72. Los marcadores de precio, cifra 13/700 con relleno de 8×4. |

**Componentes nuevos**

| Componente | Archivo | API |
|---|---|---|
| `AvisoSolicitudesOcultasCampo` (organismo) | `lib/nucleo/marketplace/ui/aviso_solicitudes_ocultas_campo.dart` | `cantidad` (la da el servidor), `departamento` (opcional, «En Santa Cruz»), `accion` (opcional, p. ej. elegir el departamento). Tarjeta `cabecera` de radio 24 con candado en un círculo green-100, la cifra en mono 36/700 y «Hay N solicitudes abiertas que no puedes ver hasta que te aprueben» con el detalle. Sin lotes, clientes ni ubicación. Se lee como un bloque. Lo que ve el operador sin aprobar en lugar del mapa; falta que el contrato exponga el conteo para conectarlo. |
| `PastillaColaOferta` + `EstadoColaOferta` (átomo) | `lib/nucleo/marketplace/ui/pastilla_cola_oferta.dart` | `estado`: `enCola` («Tu oferta está en cola», reloj, neutra), `laEstaViendo` («El cliente la está viendo», ojo, info) o `enConversacion` («En conversación», globos, éxito). Nunca posición ni datos de otros. Falta que el contrato exponga el estado para conectarlo. |
| Piezas del mercado (privadas de la feature) | `lib/operador/negociacion/presentation/piezas_mercado.dart` | `ladoTactilOperador(context)` (56, o 72 en campo), `TarjetaSolicitudAbierta` (la `TarjetaFotoFilaCampo` de una solicitud con la foto del cultivo, «40 ha · Bs 121/ha», dónde queda y sus pastillas), `EsqueletoTarjetaSolicitud`, `CampanaMercado` (la `CampanaAvisos` en un círculo de superficie con borde, sombra suave y el contador ámbar) y `PastillaDisponibilidad` (lee `DisponibilidadCubit`; abre Disponibilidad; superficie con borde y sombra suave para flotar sobre el mapa; «Ocupado» en el tono secundario, sin ámbar). |
| Pines del mercado | `lib/operador/negociacion/presentation/mapa_solicitudes.dart` | `MapaSolicitudes`: pin de precio ámbar (`ambar`, texto `sobreAmbar`; urgente con ícono de prioridad y «hoy» escrito), anillo de superficie, el elegido crece 1,15 con anillo de 3 en el color del texto (160 ms, de golpe con «reducir movimiento»); objetivo táctil de 56; clave `pin-<id>`. Encuadra las solicitudes cuando llegan aunque el mapa se haya montado mientras cargaba. |

Imagen nueva: `ImagenesCampo.operadorCargandoDron` (`assets/imagenes/operador_cargando_dron.jpg`, licencia por verificar en `FUENTES.md`), en el vacío del mercado.

### Burbujas de chat compartidas (ADR 0029)

`BurbujaTextoChatCampo`, `BurbujaFotoChatCampo` y `EventoSistemaChatCampo` (`componentes/chat_campo.dart`, sobre el paquete `chat_bubbles`) las usa el chat del cliente y, desde la FASE 6, el chat del operador (`proveedor/negociacion/presentation/chat_pantalla.dart`): un operador solo manda texto, así que su pantalla usa `BurbujaTextoChatCampo` (con el mismo separador de día en mono y el mismo redactor que el cliente: campo en píldora y envío circular de 56) y deja `BurbujaFotoChatCampo`/`EventoSistemaChatCampo` para cuando el chat del operador sume fotos o eventos del sistema. `BotonSecundarioCampo` del operador también converge con el OutlinedButton suelto que algunas pantallas de `proveedor/negociacion` y `proveedor/ejecucion` dibujaban a mano con el tema por omisión.

### Fotos: mosaico, tira y página (`galeria_fotos_campo.dart`, `tira_fotos_campo.dart`, `pagina_fotos_campo.dart`)

Tres vistas de las mismas `FotoGaleriaCampo` y un solo visor (`VisorFotosCampo`: pantalla completa, pellizcar, deslizar, «N de M», cerrar con ✕ o arrastrando; «reducir movimiento» lo abre sin transición). `GaleriaFotosCampo` es el mosaico de la ficha; `TiraFotosCampo` es una fila de miniaturas cuadradas de 88 (mínimo 56) con desplazamiento horizontal (el cliente la usa para las fotos del dron de cada oferta); `PaginaFotosCampo` es la página «todas las fotos»: cuadrícula de miniaturas (tres por fila a 360), cabecera con volver del tamaño táctil de cada app (56 en el operador) y los estados carga con esqueleto, vacío, error y sin red con «Reintentar» (`EstadoPaginaFotosCampo`). La tira y la página pintan `FotoGaleriaCampo.miniatura` (el `url_miniatura` de la API; sin él, el original) y solo el visor pide el original. Las imágenes de red usan la caché de imágenes de la app, y la foto no se guarda en ningún otro sitio.

### Detalle de solicitud compartido (ADR 0060, `lib/nucleo/marketplace/solicitudes/presentation/`)

Las piezas del detalle de una solicitud, iguales en las dos apps (detalle del cliente y `SolicitudAbiertaPantalla` del operador); se importan juntas con `solicitud_detalle_comun.dart`.

| Pieza | Archivo | Qué hace |
|---|---|---|
| `DetalleSolicitudConMapa` | `detalle_solicitud_con_mapa.dart` | Esqueleto del detalle: `heroe` (el `MapaLote` o la foto del cultivo) a sangre con `altoHeroe`, la hoja de esquinas altas (`RadioCampo.hoja`) con el `cuerpo` de cada app y su `margen`, los controles flotantes `volver` y `ampliar`, `alTocarHeroe` (todo el mapa abre la pantalla completa; el lector anuncia solo `ampliar`), `anchoMaximo` en pantallas anchas y la `barra` de acciones anclada abajo. |
| `TituloPropiedadSolicitud` | `encabezado_solicitud.dart` | El nombre de la propiedad como encabezado (semántica de título), con el `estilo` que da la pantalla. Solo con un nombre real: mientras carga, un esqueleto, nunca un texto inventado. |
| `PuntoEnMapsSolicitud` | `encabezado_solicitud.dart` | El punto del lote con «Abrir en Google Maps» (`BotonAbrirEnMapsCampo` sin ancho completo, alineado al inicio): abre la app de mapas con `url_launcher` en modo externo. El pin del punto en `MapaLote` va en `pinUbicacion` (rojo de ubicación). |
| `FilaDatoSolicitud` | `fila_dato_solicitud.dart` | Fila de dato: `icono`, `etiqueta`, `valor`; `largo` pone el valor debajo de la etiqueta (también con el texto muy ampliado); `aviso` resalta el ícono (acceso difícil). Se lee «etiqueta: valor». |
| `ListaDatosSolicitud` | `fila_dato_solicitud.dart` | Las `filas` (`FilaDatoSolicitud`) sin caja, separadas por una línea fina de `borde`. |

## Dependencia nueva

`flutter_svg: ^2.5.1` — la usan `lib/nucleo/ui/componentes/ilustracion_campo.dart` (ilustraciones de `assets/ilustraciones/`) y `lib/nucleo/marketplace/ui/avatar_aleatorio.dart` (avatares de avataaars). Ya no pinta íconos (ADR 0028, retirada).

`date_picker_plus: ^8.0.0` — solo la usa `lib/nucleo/ui/componentes/selector_fecha_tres_cuadros_campo.dart` para los calendarios de año, mes y día de las hojas de fecha. Motivo: un calendario tematizable por celda, con locale `es` vía `intl` y la semana configurable desde el lunes, en lugar de una rejilla propia. MIT, requiere Flutter 3.47; sus dependencias (`intl`, `material_ui`) ya estaban en el lock.

## Pruebas

Cada componente de este documento tiene su prueba de widget (sin golden) en `test/nucleo/ui/`, junto al resto del catálogo. Las páginas del perfil tienen sus goldens en `test/ui/ui_perfil_paginas/` (datos personales, eliminar mi cuenta, apariencia y canales) y en `test/ui/ui_pantallas_fase4/` (perfil, calificaciones y contactos); las del operador (Perfil, Disponibilidad, Mis drones, Estado de tu cuenta, Mis documentos y Documentos, claro y oscuro, 360, 412 y 360 al 200 %) en `test/ui/ui_perfil_operador/`. Los goldens de documentos usan datos sin fotos: la página nunca muestra una imagen del documento.
