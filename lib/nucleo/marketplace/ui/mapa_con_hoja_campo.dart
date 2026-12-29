import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/controles_mapa_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../../ui/transiciones_campo.dart';
import '../dominio/geo.dart';
import 'ambito_mapa_campo.dart';
import 'area_tapada_mapa_campo.dart';
import 'boton_circular_mapa_campo.dart';
import 'boton_mi_ubicacion_campo.dart';
import 'capa_mapa_campo.dart';
import 'mapa_expandible_campo.dart';

/// Alturas de la hoja de [MapaConHojaCampo].
enum PosicionHojaCampo {
  /// Solo el asa y el encabezado: el mapa casi entero a la vista.
  minima,

  /// Media pantalla: el mapa arriba sigue visible y usable.
  media,

  /// Página completa: la hoja tapa el mapa.
  completa,
}

/// Mueve la hoja de un [MapaConHojaCampo] desde fuera: al tocar un pin, la
/// pantalla la lleva a media altura y desplaza la lista hasta su tarjeta.
class ControladorMapaConHojaCampo extends ChangeNotifier {
  _MapaConHojaCampoState? _estado;

  /// Altura en la que quedó la hoja (la más cercana mientras se arrastra).
  PosicionHojaCampo get posicion =>
      _estado?._posicion ?? PosicionHojaCampo.media;

  /// Si el mapa está ampliado: la hoja bajó a su mínimo con el botón
  /// «Ampliar mapa» y nadie la ha subido desde entonces.
  bool get ampliado => _estado?._ampliado ?? false;

  /// Hace lo mismo que el botón «Ampliar mapa» / «Reducir mapa».
  Future<void> alternarAmpliado() async => _estado?._alternarAmpliado();

  /// Lleva la hoja a [posicion], con un salto si se pidió reducir el
  /// movimiento.
  Future<void> irA(PosicionHojaCampo posicion) async => _estado?._irA(posicion);

  /// Desplaza la lista de la hoja hasta el widget de [clave] (si estaba
  /// contraída, la sube a media altura antes).
  Future<void> mostrar(GlobalKey clave) async => _estado?._mostrar(clave);

  /// El mapa del ámbito de la hoja (para mover la cámara desde una acción
  /// del [MapaConHojaCampo.grupo], p. ej. «Usar mi ubicación»).
  MapaControladoCampo? get mapa =>
      _estado?._ambito.currentState as MapaControladoCampo?;

  void _avisar() => notifyListeners();
}

/// Organismo «mapa con hoja»: el [mapa] ocupa el espacio y encima vive una
/// hoja inferior no modal que se arrastra entre dos alturas, media pantalla
/// y página completa, más una mínima opcional con el asa y el [titulo] a la
/// vista ([conMinima]). El mapa se acomoda al espacio que la hoja deja libre
/// (hasta media pantalla): su centro, y un pin central, quedan siempre a la
/// vista.
///
/// La hoja (fondo `bg`, radio superior 32, asa de 44×5) se suelta en la
/// altura más cercana con la física del gesto; con «reducir movimiento» el
/// cambio es un salto. Sus alturas también se cambian sin gesto: el botón del
/// encabezado («Ver a pantalla completa» / «Ver el mapa») y las acciones de
/// subir y bajar del asa para el lector de pantalla, que anuncia en qué
/// altura quedó.
///
/// No tiene estado de negocio: el contenido de la hoja ([hoja]) y del mapa
/// llegan armados. Las [hoja] se construyen todas (no en diferido) para que
/// [ControladorMapaConHojaCampo.mostrar] pueda llegar a cualquiera: sirve
/// para listas cortas (decenas de tarjetas) y formularios.
///
/// Con [alCerrar] pone «Cerrar el mapa» arriba a la izquierda; [acciones]
/// van arriba a la derecha (p. ej. «Ver el mapa en pantalla completa») y,
/// debajo, los botones de zoom ([conZoom], `ControlesZoomMapaCampo`). Un
/// [buscador] (el de lugares) ocupa el ancho de arriba junto a «Cerrar el
/// mapa», y las acciones y el zoom bajan a su derecha. El mapa y esos
/// controles comparten un `AmbitoMapaCampo`: el [mapa] tiene que tomar su
/// controlador de ahí (lo hacen `MapaPuntosCampo`, `MapaPuntoCentralCampo` y
/// `MapaLote`). En lugar del buscador puede ir una fila [superior] propia
/// (p. ej. la disponibilidad y la campana del inicio del operador). Con
/// [sombraControles] los controles flotantes llevan la sombra suave de
/// `ElevacionCampo`, para leerse sobre un mapa a sangre. El [pie] queda
/// anclado debajo de la hoja en cualquier altura; puede aparecer y
/// desaparecer (entra y sale cambiando de alto, o de golpe con «reducir
/// movimiento») sin que el mapa ni la hoja pierdan su estado. Para abrirlo
/// a pantalla completa, [MapaConHojaCampo.abrir].
///
/// Con [compacto] sigue el patrón de Apple Maps: los controles flotantes son
/// chicos y translúcidos (`BotonMapaCampo`, 44 visibles con el área de toque
/// de [ladoControles] alrededor), las acciones de la derecha van juntas en
/// una sola cápsula ([grupo], `GrupoBotonesMapaCampo`) y sin los botones de
/// zoom, que reemplaza el gesto de pellizcar: solo aparecen, dentro de la
/// misma cápsula, con la navegación accesible del sistema (lector de
/// pantalla o acceso con interruptores), que no puede pellizcar. La hoja es
/// translúcida, con el mapa desenfocado detrás, y su título sube a 20/800.
///
/// Con [conMiUbicacion] pone el botón flotante «Usar mi ubicación»
/// (`BotonMiUbicacionCampo`, del lado de [ladoControles]) abajo a la
/// derecha del mapa, apoyado sobre la hoja y alineado con los controles de
/// arriba: sube y baja con ella y se oculta cuando la hoja tapa el mapa.
/// Encima va «Cambiar capa» ([conCapas], solo sobre Google Maps).
class MapaConHojaCampo extends StatefulWidget {
  const MapaConHojaCampo({
    required this.mapa,
    required this.titulo,
    required this.hoja,
    this.controlador,
    this.inicial = PosicionHojaCampo.media,
    this.conMinima = true,
    this.alCerrar,
    this.acciones = const [],
    this.conZoom = true,
    this.buscador,
    this.superior,
    this.sombraControles = false,
    this.pie,
    this.ladoControles = ObjetivoTactilCampo.minimo,
    this.compacto = false,
    this.grupo = const [],
    this.ampliable = false,
    this.conMiUbicacion = false,
    this.conCapas = true,
    this.zoomMiUbicacion = 15,
    this.alUbicar,
    super.key,
  });

  final Widget mapa;

  /// Encabezado de la hoja, siempre visible (17/800).
  final String titulo;

  /// Contenido de la hoja, bajo el encabezado.
  final List<Widget> hoja;

  final ControladorMapaConHojaCampo? controlador;
  final PosicionHojaCampo inicial;

  /// Con la altura mínima (asa y encabezado) además de media y completa.
  final bool conMinima;
  final VoidCallback? alCerrar;
  final List<Widget> acciones;

  /// Con los botones «Acercar el mapa» y «Alejar el mapa» bajo [acciones].
  final bool conZoom;

  /// Campo de búsqueda arriba, sobre el mapa (p. ej.
  /// `BuscadorLugaresMapaCampo`); mueve el mapa del ámbito.
  final Widget? buscador;

  /// Fila propia arriba, en el lugar del [buscador] (que tiene prioridad):
  /// junto a «Cerrar el mapa», con las acciones debajo a la derecha.
  final Widget? superior;

  /// «Cerrar el mapa» y el zoom con la sombra suave de `ElevacionCampo`.
  final bool sombraControles;
  final Widget? pie;

  /// Lado de «Cerrar el mapa», del zoom y del botón del encabezado de la
  /// hoja: 48 en el cliente; el operador pasa 56 (guantes) o 72 (modo campo).
  /// Las [acciones] traen el suyo.
  final double ladoControles;

  /// Controles chicos y translúcidos, hoja translúcida (patrón Apple Maps).
  final bool compacto;

  /// Con [compacto]: las acciones de la derecha, en una sola cápsula (el
  /// zoom accesible se suma al final). Van debajo de las [acciones].
  final List<AccionMapaCampo> grupo;

  /// Con [compacto]: pone al inicio del [grupo] el botón «Ampliar mapa» /
  /// «Reducir mapa», que baja la hoja a su altura mínima (el mapa libre) y,
  /// al reducir, la devuelve a la altura que tenía. Si la hoja se sube con
  /// el dedo, el mapa deja de estar ampliado.
  final bool ampliable;

  /// Con el botón flotante «Usar mi ubicación» abajo a la derecha del mapa.
  final bool conMiUbicacion;

  /// Con el botón flotante «Cambiar capa» («Mapa» / «Híbrido»,
  /// `BotonCapaMapaCampo`) abajo a la derecha, sobre «Usar mi ubicación».
  /// Solo aparece sobre Google Maps.
  final bool conCapas;

  /// Zoom al centrar en la ubicación del dispositivo.
  final double zoomMiUbicacion;

  /// La posición leída con «Usar mi ubicación», ya centrada (solo en el
  /// dispositivo).
  final ValueChanged<GeoPunto>? alUbicar;

  /// Fracción del alto en media pantalla.
  static const double fraccionMedia = 0.5;

  /// Abre [builder] (normalmente un [MapaConHojaCampo] con [alCerrar]) como
  /// página propia a pantalla completa, con la transición de una pantalla que
  /// se apila (`TransicionesCampo.modal`).
  static Future<T?> abrir<T>(BuildContext context, WidgetBuilder builder) =>
      Navigator.of(context).push<T>(
        TransicionesCampo.modal<T>(
          (context) => Scaffold(
            backgroundColor: context.paleta.fondo,
            body: Builder(builder: builder),
          ),
        ),
      );

  @override
  State<MapaConHojaCampo> createState() => _MapaConHojaCampoState();
}

class _MapaConHojaCampoState extends State<MapaConHojaCampo> {
  final _hoja = DraggableScrollableController();
  final _ambito = GlobalKey();
  late final ValueNotifier<double> _tamano;
  late PosicionHojaCampo _posicion = widget.inicial;

  /// El mapa está ampliado (hoja en su mínimo por el botón).
  bool _ampliado = false;

  /// Altura de la hoja antes de ampliar, para devolverla al reducir.
  double? _previa;

  /// Mientras el propio botón mueve la hoja, sus cuadros no cuentan como un
  /// arrastre del usuario.
  bool _moviendoPorBoton = false;

  /// Fracción mínima calculada en el último layout (depende del alto y del
  /// tamaño del texto).
  double _minima = 0.15;

  /// Alto real de la fila de arriba ([MapaConHojaCampo.buscador] o
  /// [MapaConHojaCampo.superior]), medido en el último layout.
  final _altoSuperior = ValueNotifier<double>(0);

  static const double _media = MapaConHojaCampo.fraccionMedia;
  static const double _altoAsa = 5;
  static const double _anchoAsa = 44;

  @override
  void initState() {
    super.initState();
    _tamano = ValueNotifier(
      widget.inicial == PosicionHojaCampo.completa ? 1 : _media,
    );
    widget.controlador?._estado = this;
    _hoja.addListener(_alMoverse);
  }

  @override
  void didUpdateWidget(MapaConHojaCampo anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.controlador != widget.controlador) {
      if (anterior.controlador?._estado == this) {
        anterior.controlador?._estado = null;
      }
      widget.controlador?._estado = this;
    }
  }

  @override
  void dispose() {
    if (widget.controlador?._estado == this) widget.controlador?._estado = null;
    _hoja
      ..removeListener(_alMoverse)
      ..dispose();
    _tamano.dispose();
    _altoSuperior.dispose();
    super.dispose();
  }

  double _fraccion(PosicionHojaCampo p) => switch (p) {
    PosicionHojaCampo.minima => widget.conMinima ? _minima : _media,
    PosicionHojaCampo.media => _media,
    PosicionHojaCampo.completa => 1,
  };

  void _alMoverse() {
    final t = _hoja.size;
    _tamano.value = t;
    // Subir la hoja con el dedo saca al mapa del modo ampliado.
    if (_ampliado && !_moviendoPorBoton && t > _minima + 0.02 && mounted) {
      setState(() => _ampliado = false);
      widget.controlador?._avisar();
    }
    // La altura «en la que quedó» es la más cercana; cambia al cruzar la
    // mitad entre dos alturas, no en cada cuadro.
    final cercana = PosicionHojaCampo.values
        .where((p) => widget.conMinima || p != PosicionHojaCampo.minima)
        .reduce(
          (a, b) =>
              (_fraccion(a) - t).abs() <= (_fraccion(b) - t).abs() ? a : b,
        );
    if (cercana != _posicion && mounted) {
      setState(() => _posicion = cercana);
      widget.controlador?._avisar();
    }
  }

  Future<void> _irA(PosicionHojaCampo p) async {
    if (!_hoja.isAttached || !mounted) return;
    final destino = _fraccion(p);
    if (MovimientoCampo.reducido(context)) {
      _hoja.jumpTo(destino);
    } else {
      await _hoja.animateTo(
        destino,
        duration: MovimientoCampo.media,
        curve: MovimientoCampo.movimiento,
      );
    }
  }

  /// Ampliar: guarda la altura y baja la hoja al mínimo. Reducir: la devuelve
  /// a la altura guardada (media si estaba ya en el mínimo).
  Future<void> _alternarAmpliado() async {
    if (!_hoja.isAttached || !mounted) return;
    final ampliar = !_ampliado;
    final double destino;
    if (ampliar) {
      _previa = _hoja.size > _minima + 0.02 ? _hoja.size : _media;
      destino = _fraccion(PosicionHojaCampo.minima);
    } else {
      destino = _previa ?? _media;
    }
    setState(() => _ampliado = ampliar);
    widget.controlador?._avisar();
    _moviendoPorBoton = true;
    try {
      if (MovimientoCampo.reducido(context)) {
        _hoja.jumpTo(destino);
      } else {
        await _hoja.animateTo(
          destino,
          duration: MovimientoCampo.media,
          curve: MovimientoCampo.movimiento,
        );
      }
    } finally {
      _moviendoPorBoton = false;
    }
  }

  Future<void> _mostrar(GlobalKey clave) async {
    if (_posicion == PosicionHojaCampo.minima) {
      await _irA(PosicionHojaCampo.media);
    }
    await WidgetsBinding.instance.endOfFrame;
    final contexto = clave.currentContext;
    if (contexto == null || !contexto.mounted || !mounted) return;
    await Scrollable.ensureVisible(
      contexto,
      alignment: 0.1,
      duration: MovimientoCampo.duracion(context, MovimientoCampo.media),
      curve: MovimientoCampo.movimiento,
    );
  }

  PosicionHojaCampo? get _arriba => switch (_posicion) {
    PosicionHojaCampo.minima => PosicionHojaCampo.media,
    PosicionHojaCampo.media => PosicionHojaCampo.completa,
    PosicionHojaCampo.completa => null,
  };

  PosicionHojaCampo? get _abajo => switch (_posicion) {
    PosicionHojaCampo.minima => null,
    PosicionHojaCampo.media =>
      widget.conMinima ? PosicionHojaCampo.minima : null,
    PosicionHojaCampo.completa => PosicionHojaCampo.media,
  };

  /// Lo que tapa la barra del sistema abajo (los tres botones de Android,
  /// la barra de gestos o el indicador de inicio de iOS) cuando la hoja llega
  /// al borde de la pantalla. Con [MapaConHojaCampo.pie] es cero: el pie ya
  /// deja ese espacio con su `SafeArea`.
  double _insetInferior(BuildContext context) =>
      widget.pie == null ? MediaQuery.viewPaddingOf(context).bottom : 0;

  /// Alto del asa y del encabezado, para la altura mínima; sin pie, más el
  /// inset del sistema, así el título nunca queda bajo la barra.
  double _altoEncabezado(BuildContext context) {
    final fila = math.max(
      widget.ladoControles,
      MediaQuery.textScalerOf(context).scale(17) * 1.4,
    );
    return EspaciadoCampo.m * 2 +
        _altoAsa +
        fila +
        EspaciadoCampo.s +
        _insetInferior(context);
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final reducido = MovimientoCampo.reducido(context);
    final margenSuperior = MediaQuery.paddingOf(context).top;
    final cuerpo = LayoutBuilder(
      builder: (context, c) {
        final alto = c.maxHeight;
        _minima = (_altoEncabezado(context) / alto).clamp(0.05, _media - 0.05);
        final minima = widget.conMinima ? _minima : _media;
        // La sombra de la hoja no se sale del organismo (sobre el pie de la
        // pantalla que lo contiene).
        return ClipRect(
          child: Stack(
            children: [
              ValueListenableBuilder<double>(
                valueListenable: _tamano,
                builder: (context, t, mapa) => Positioned(
                  left: 0,
                  top: 0,
                  right: 0,
                  // El mapa ocupa lo que la hoja deja libre (hasta media
                  // pantalla), así su centro queda a la vista.
                  bottom: math.max(
                    0,
                    alto * math.min(t, _media) - RadioCampo.hoja,
                  ),
                  child: mapa!,
                ),
                child: RepaintBoundary(
                  child: ValueListenableBuilder<double>(
                    valueListenable: _altoSuperior,
                    builder: (context, superior, mapa) => AreaTapadaMapaCampo(
                      tapado: _tapado(margenSuperior, superior),
                      child: mapa!,
                    ),
                    child: widget.mapa,
                  ),
                ),
              ),
              if (_conControles)
                Positioned(
                  left: 0,
                  top: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      // En compacto, el borde visible de los botones queda a
                      // 16 del borde: su área de toque sobresale hacia afuera.
                      padding: EdgeInsets.all(_margenControles),
                      child: _controles(context),
                    ),
                  ),
                ),
              if (widget.conMiUbicacion || widget.conCapas)
                ValueListenableBuilder<double>(
                  valueListenable: _tamano,
                  builder: (context, t, boton) {
                    // Sobre la hoja hasta media pantalla; más arriba la hoja
                    // tapa el mapa y el botón se aparta (sin toque ni lector).
                    final tapado = t > _media + 0.02;
                    return Positioned(
                      // El borde visible, a 16 del borde como los de arriba.
                      right:
                          EspaciadoCampo.l -
                          (widget.ladoControles -
                                  BotonCircularMapaCampo.visibleDe(
                                    widget.ladoControles,
                                  )) /
                              2,
                      bottom: alto * math.min(t, _media) + EspaciadoCampo.m,
                      child: IgnorePointer(
                        ignoring: tapado,
                        child: ExcludeSemantics(
                          excluding: tapado,
                          child: AnimatedOpacity(
                            opacity: tapado ? 0 : 1,
                            duration: MovimientoCampo.duracion(
                              context,
                              MovimientoCampo.rapida,
                            ),
                            child: boton,
                          ),
                        ),
                      ),
                    );
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.conCapas)
                        BotonCapaMapaCampo(lado: widget.ladoControles),
                      if (widget.conCapas && widget.conMiUbicacion)
                        const SizedBox(height: EspaciadoCampo.s),
                      if (widget.conMiUbicacion)
                        BotonMiUbicacionCampo(
                          lado: widget.ladoControles,
                          zoom: widget.zoomMiUbicacion,
                          alUbicar: widget.alUbicar,
                        ),
                    ],
                  ),
                ),
              DraggableScrollableSheet(
                controller: _hoja,
                initialChildSize: _fraccion(widget.inicial),
                minChildSize: minima,
                maxChildSize: 1,
                snap: true,
                snapSizes: widget.conMinima ? const [_media] : null,
                // Con movimiento reducido el soltar es un salto (Flutter exige
                // una duración mayor que cero); si no, la física del gesto.
                snapAnimationDuration: reducido
                    ? const Duration(milliseconds: 1)
                    : null,
                builder: (context, scroll) => ValueListenableBuilder<double>(
                  valueListenable: _tamano,
                  builder: (context, t, contenido) {
                    // De media a completa, el radio se cierra y el encabezado
                    // baja bajo la barra de estado.
                    final avance = ((t - _media) / (1 - _media)).clamp(
                      0.0,
                      1.0,
                    );
                    final radio = RadioCampo.hoja * (1 - avance);
                    final relleno = Padding(
                      padding: EdgeInsets.only(top: margenSuperior * avance),
                      child: contenido,
                    );
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        color: widget.compacto ? null : paleta.fondo,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(radio),
                        ),
                        boxShadow: ElevacionCampo.sombras(paleta, 3),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(radio),
                        ),
                        child: widget.compacto
                            // Translúcida, con el mapa desenfocado detrás.
                            ? BackdropFilter(
                                filter: ImageFilter.blur(
                                  sigmaX: ControlFlotanteCampo.desenfoque,
                                  sigmaY: ControlFlotanteCampo.desenfoque,
                                ),
                                child: ColoredBox(
                                  color: _fondoHoja(paleta),
                                  child: relleno,
                                ),
                              )
                            : relleno,
                      ),
                    );
                  },
                  child: CustomScrollView(
                    key: const ValueKey('mapa-con-hoja-lista'),
                    controller: scroll,
                    slivers: [
                      PinnedHeaderSliver(child: _encabezado(context)),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          EspaciadoCampo.margenCliente,
                          EspaciadoCampo.xs,
                          EspaciadoCampo.margenCliente,
                          EspaciadoCampo.xl +
                              (widget.pie == null
                                  ? MediaQuery.viewPaddingOf(context).bottom
                                  : 0),
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: widget.hoja,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
    final pie = widget.pie;
    final zonaPie = pie == null
        ? const SizedBox(width: double.infinity)
        : ColoredBox(
            color: paleta.fondo,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  EspaciadoCampo.margenCliente,
                  EspaciadoCampo.s,
                  EspaciadoCampo.margenCliente,
                  EspaciadoCampo.m,
                ),
                child: pie,
              ),
            ),
          );
    // Siempre la misma estructura: el pie puede aparecer y desaparecer sin
    // que el mapa ni la hoja se vuelvan a crear. Entra cambiando de alto y,
    // con «reducir movimiento», de golpe.
    return AmbitoMapaCampo(
      key: _ambito,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: cuerpo),
          if (reducido)
            zonaPie
          else
            AnimatedSize(
              duration: MovimientoCampo.rapida,
              curve: MovimientoCampo.entrada,
              alignment: Alignment.topCenter,
              child: zonaPie,
            ),
        ],
      ),
    );
  }

  /// Fondo de la hoja: translúcido en compacto (opaco en el modo campo).
  Color _fondoHoja(PaletaCampo paleta) => widget.compacto
      ? paleta.fondo.withValues(
          alpha: paleta.esCampo ? 1 : ControlFlotanteCampo.opacidadHoja,
        )
      : paleta.fondo;

  bool get _conControles =>
      widget.alCerrar != null ||
      widget.acciones.isNotEmpty ||
      widget.grupo.isNotEmpty ||
      widget.ampliable ||
      widget.conZoom ||
      widget.buscador != null ||
      widget.superior != null;

  /// «Cerrar el mapa» (y el buscador) arriba; las acciones y el zoom a la
  /// derecha, en una columna.
  Widget _controles(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final derecha = [
      ...widget.acciones,
      if (widget.compacto)
        _GrupoConZoom(
          acciones: [
            if (widget.ampliable)
              AccionMapaCampo(
                clave: const ValueKey('mapa-con-hoja-ampliar'),
                icono: _ampliado
                    ? Icons.close_fullscreen_rounded
                    : Icons.open_in_full_rounded,
                tooltip: _ampliado ? l10n.mapaReducir : l10n.mapaAmpliar,
                onPressed: _alternarAmpliado,
              ),
            ...widget.grupo,
          ],
          conZoom: widget.conZoom,
          areaToque: widget.ladoControles,
        )
      else if (widget.conZoom)
        ControlesZoomMapaCampo(
          lado: widget.ladoControles,
          sombra: widget.sombraControles,
        ),
    ];
    final columna = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, a) in derecha.indexed) ...[
          if (i > 0)
            SizedBox(
              height: widget.compacto ? EspaciadoCampo.xs : EspaciadoCampo.s,
            ),
          a,
        ],
      ],
    );
    final cerrar = widget.alCerrar == null
        ? null
        : widget.compacto
        ? BotonMapaCampo(
            key: const ValueKey('mapa-con-hoja-cerrar'),
            accion: AccionMapaCampo(
              icono: Icons.close_rounded,
              tooltip: l10n.mapaExpandibleCerrar,
              onPressed: widget.alCerrar,
            ),
            areaToque: widget.ladoControles,
          )
        : ControlMapaCampo(
            key: const ValueKey('mapa-con-hoja-cerrar'),
            icono: Icons.close_rounded,
            tooltip: l10n.mapaExpandibleCerrar,
            onPressed: widget.alCerrar!,
            lado: widget.ladoControles,
            sombra: widget.sombraControles,
          );
    // La fila [superior] se alinea por lo que se ve: en compacto, los
    // botones dejan su área táctil hacia afuera y lo suyo (avatar, cápsula)
    // no tiene esa holgura, así que se le suma a la izquierda.
    final superior = widget.superior;
    final buscador =
        widget.buscador ??
        (superior == null || !widget.compacto || cerrar != null
            ? superior
            : Padding(
                padding: EdgeInsetsDirectional.only(
                  start: EspaciadoCampo.l - _margenControles,
                ),
                child: superior,
              ));
    if (buscador == null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [?cerrar, const Spacer(), columna],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (cerrar != null) ...[
              cerrar,
              const SizedBox(width: EspaciadoCampo.s),
            ],
            Expanded(
              child: MedidorDeAltoCampo(
                alMedir: (alto) {
                  if (mounted) _altoSuperior.value = alto;
                },
                child: buscador,
              ),
            ),
          ],
        ),
        if (derecha.isNotEmpty) ...[
          const SizedBox(height: EspaciadoCampo.s),
          columna,
        ],
      ],
    );
  }

  /// Margen de la fila de controles de arriba.
  double get _margenControles => widget.compacto
      ? math.max(
          0,
          EspaciadoCampo.l -
              (widget.ladoControles - ControlFlotanteCampo.visible) / 2,
        )
      : EspaciadoCampo.l;

  /// Lo que flota sobre el mapa: la fila de arriba bajo la barra de estado,
  /// la esquina de la hoja abajo y los botones a los lados (lo que se ve de
  /// ellos).
  EdgeInsets _tapado(double margenSuperior, double superior) {
    final lado =
        EspaciadoCampo.l +
        BotonCircularMapaCampo.visibleDe(widget.ladoControles) +
        EspaciadoCampo.xs;
    return EdgeInsets.fromLTRB(
      lado,
      superior == 0
          ? margenSuperior
          : margenSuperior + _margenControles + superior + EspaciadoCampo.s,
      lado,
      RadioCampo.hoja,
    );
  }

  /// Asa y encabezado: siempre a la vista, y desde ellos también se arrastra.
  Widget _encabezado(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    String nombre(PosicionHojaCampo p) => switch (p) {
      PosicionHojaCampo.minima => l10n.mapaHojaMinima,
      PosicionHojaCampo.media => l10n.mapaHojaMedia,
      PosicionHojaCampo.completa => l10n.mapaHojaCompleta,
    };
    final estado = nombre(_posicion);
    final arriba = _arriba;
    final abajo = _abajo;
    final completa = _posicion == PosicionHojaCampo.completa;
    return ColoredBox(
      // Tapa lo que pasa por debajo al desplazar; en compacto, con el mismo
      // fondo translúcido de la hoja (casi no se distingue de ella).
      color: _fondoHoja(paleta),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            key: const ValueKey('mapa-con-hoja-asa'),
            container: true,
            liveRegion: true,
            label: l10n.mapaHojaAsa(widget.titulo),
            value: estado,
            // Un control ajustable anuncia a qué altura irá al subir o bajar.
            increasedValue: arriba == null ? null : nombre(arriba),
            decreasedValue: abajo == null ? null : nombre(abajo),
            onIncrease: arriba == null ? null : () => _irA(arriba),
            onDecrease: abajo == null ? null : () => _irA(abajo),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.m),
              child: Center(
                child: Container(
                  width: _anchoAsa,
                  height: _altoAsa,
                  decoration: BoxDecoration(
                    color: paleta.bordeFuerte,
                    borderRadius: BorderRadius.circular(RadioCampo.capsula),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              EspaciadoCampo.margenCliente,
              0,
              EspaciadoCampo.s,
              EspaciadoCampo.s,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      widget.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (widget.compacto
                                  ? TipografiaCampo.tituloPagina
                                  : TipografiaCampo.tituloSeccion)
                              .copyWith(color: paleta.texto),
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('mapa-con-hoja-alternar'),
                  tooltip: completa
                      ? l10n.mapaHojaVerMapa
                      : l10n.mapaHojaVerCompleta,
                  constraints: BoxConstraints(
                    minWidth: widget.ladoControles,
                    minHeight: widget.ladoControles,
                  ),
                  icon: Icon(
                    completa
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_up_rounded,
                    color: paleta.texto,
                  ),
                  onPressed: () => _irA(
                    completa
                        ? PosicionHojaCampo.media
                        : PosicionHojaCampo.completa,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// La cápsula de la derecha en compacto: las acciones del [MapaConHojaCampo]
/// y, si el sistema pide navegación accesible (lector de pantalla o acceso
/// con interruptores, que no pueden pellizcar), «Acercar» y «Alejar» al
/// final, apagados en su límite.
class _GrupoConZoom extends StatelessWidget {
  const _GrupoConZoom({
    required this.acciones,
    required this.conZoom,
    required this.areaToque,
  });

  final List<AccionMapaCampo> acciones;
  final bool conZoom;
  final double areaToque;

  @override
  Widget build(BuildContext context) {
    final ambito = AmbitoMapaCampo.de(context);
    final accesible = MediaQuery.accessibleNavigationOf(context);
    if (!conZoom || !accesible || ambito == null) {
      return GrupoBotonesMapaCampo(acciones: acciones, areaToque: areaToque);
    }
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<double?>(
      valueListenable: ambito.zoom,
      builder: (context, zoom, _) => GrupoBotonesMapaCampo(
        areaToque: areaToque,
        acciones: [
          ...acciones,
          AccionMapaCampo(
            clave: const ValueKey('mapa-acercar'),
            icono: Icons.add_rounded,
            tooltip: l10n.mapaExpandibleAcercar,
            onPressed: zoom != null && zoom >= AmbitoMapaCampo.zoomMaximo
                ? null
                : ambito.acercar,
          ),
          AccionMapaCampo(
            clave: const ValueKey('mapa-alejar'),
            icono: Icons.remove_rounded,
            tooltip: l10n.mapaExpandibleAlejar,
            onPressed: zoom != null && zoom <= AmbitoMapaCampo.zoomMinimo
                ? null
                : ambito.alejar,
          ),
        ],
      ),
    );
  }
}
