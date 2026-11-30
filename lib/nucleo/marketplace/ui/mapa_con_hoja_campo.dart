import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../../ui/transiciones_campo.dart';
import 'ambito_mapa_campo.dart';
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

  /// Lleva la hoja a [posicion], con un salto si se pidió reducir el
  /// movimiento.
  Future<void> irA(PosicionHojaCampo posicion) async => _estado?._irA(posicion);

  /// Desplaza la lista de la hoja hasta el widget de [clave] (si estaba
  /// contraída, la sube a media altura antes).
  Future<void> mostrar(GlobalKey clave) async => _estado?._mostrar(clave);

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
/// (p. ej. la disponibilidad y la campana del inicio del piloto). Con
/// [sombraControles] los controles flotantes llevan la sombra suave de
/// `ElevacionCampo`, para leerse sobre un mapa a sangre. El [pie] queda
/// anclado debajo de la hoja en cualquier altura; puede aparecer y
/// desaparecer (entra y sale cambiando de alto, o de golpe con «reducir
/// movimiento») sin que el mapa ni la hoja pierdan su estado. Para abrirlo
/// a pantalla completa, [MapaConHojaCampo.abrir].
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
  /// hoja: 48 en el cliente; el piloto pasa 56 (guantes) o 72 (modo campo).
  /// Las [acciones] traen el suyo.
  final double ladoControles;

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
  late final ValueNotifier<double> _tamano;
  late PosicionHojaCampo _posicion = widget.inicial;

  /// Fracción mínima calculada en el último layout (depende del alto y del
  /// tamaño del texto).
  double _minima = 0.15;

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

  /// Alto del asa y del encabezado, para la altura mínima.
  double _altoEncabezado(BuildContext context) {
    final fila = math.max(
      widget.ladoControles,
      MediaQuery.textScalerOf(context).scale(17) * 1.4,
    );
    return EspaciadoCampo.m * 2 + _altoAsa + fila + EspaciadoCampo.s;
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
                child: RepaintBoundary(child: widget.mapa),
              ),
              if (_conControles)
                Positioned(
                  left: 0,
                  top: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.all(EspaciadoCampo.l),
                      child: _controles(context),
                    ),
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
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        color: paleta.fondo,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(radio),
                        ),
                        boxShadow: ElevacionCampo.sombras(paleta, 3),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(radio),
                        ),
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: margenSuperior * avance,
                          ),
                          child: contenido,
                        ),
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
                                  ? MediaQuery.paddingOf(context).bottom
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

  bool get _conControles =>
      widget.alCerrar != null ||
      widget.acciones.isNotEmpty ||
      widget.conZoom ||
      widget.buscador != null ||
      widget.superior != null;

  /// «Cerrar el mapa» (y el buscador) arriba; las acciones y el zoom a la
  /// derecha, en una columna.
  Widget _controles(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final derecha = [
      ...widget.acciones,
      if (widget.conZoom)
        ControlesZoomMapaCampo(
          lado: widget.ladoControles,
          sombra: widget.sombraControles,
        ),
    ];
    final columna = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, a) in derecha.indexed) ...[
          if (i > 0) const SizedBox(height: EspaciadoCampo.s),
          a,
        ],
      ],
    );
    final cerrar = widget.alCerrar == null
        ? null
        : ControlMapaCampo(
            key: const ValueKey('mapa-con-hoja-cerrar'),
            icono: Icons.close_rounded,
            tooltip: l10n.mapaExpandibleCerrar,
            onPressed: widget.alCerrar!,
            lado: widget.ladoControles,
            sombra: widget.sombraControles,
          );
    final buscador = widget.buscador ?? widget.superior;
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
            Expanded(child: buscador),
          ],
        ),
        if (derecha.isNotEmpty) ...[
          const SizedBox(height: EspaciadoCampo.s),
          columna,
        ],
      ],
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
      color: paleta.fondo,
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
                      style: TipografiaCampo.tituloSeccion.copyWith(
                        color: paleta.texto,
                      ),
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
