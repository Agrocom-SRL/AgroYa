part of 'mapa_lote.dart';

/// [MapaLote] sobre Google Maps: los mismos contornos (el elegido en el
/// acento, el resto atenuado), la estela del dron y su posición. Encuadra
/// los [puntos] al crearse y se conecta al `AmbitoMapaCampo` que lo contiene
/// (zoom y recentrado a pantalla completa).
class _MapaLoteGoogle extends StatefulWidget {
  const _MapaLoteGoogle({
    required this.lotes,
    required this.seleccionado,
    required this.posicionDron,
    required this.trazado,
    required this.interactivo,
    required this.alSeleccionar,
    required this.relleno,
    required this.puntos,
  });

  final List<Lote> lotes;
  final Lote? seleccionado;
  final GeoPunto? posicionDron;
  final List<GeoPunto> trazado;
  final bool interactivo;
  final ValueChanged<Lote>? alSeleccionar;
  final EdgeInsets relleno;

  /// Lo que queda a la vista al abrir.
  final List<GeoPunto> puntos;

  static const double _zoomEncuadre = 16.5;

  @override
  State<_MapaLoteGoogle> createState() => _MapaLoteGoogleState();
}

class _MapaLoteGoogleState extends State<_MapaLoteGoogle>
    with MotorGoogleCampo<_MapaLoteGoogle> {
  final _bitmaps = CacheBitmapsGoogle();

  void _repintar() {
    if (mounted) setState(() {});
  }

  Future<void> _alCrear(gm.GoogleMapController mapa) async {
    alCrearGoogle(mapa);
    await encuadrar(
      widget.puntos,
      relleno: widget.relleno,
      zoomMaximo: _MapaLoteGoogle._zoomEncuadre,
    );
  }

  Set<gm.Polygon> _poligonos(PaletaCampo paleta) {
    final elegido = widget.seleccionado;
    final alSeleccionar = widget.alSeleccionar;
    return {
      for (final l in widget.lotes)
        gm.Polygon(
          polygonId: gm.PolygonId('lote-${l.id}'),
          points: [for (final p in l.poligono) aLatLngGoogle(p)],
          fillColor:
              (l.id == elegido?.id || elegido == null
                      ? paleta.acento
                      : paleta.textoSecundario)
                  .withValues(alpha: l.id == elegido?.id ? 0.38 : 0.2),
          strokeColor: l.id == elegido?.id || elegido == null
              ? paleta.acentoTexto
              : paleta.textoSecundario,
          strokeWidth: l.id == elegido?.id ? 3 : 2,
          zIndex: l.id == elegido?.id ? 1 : 0,
          consumeTapEvents: alSeleccionar != null,
          onTap: alSeleccionar == null ? null : () => alSeleccionar(l),
        ),
    };
  }

  Set<gm.Polyline> _lineas(PaletaCampo paleta) => {
    if (widget.trazado.length > 1)
      gm.Polyline(
        polylineId: const gm.PolylineId('trazado'),
        points: [for (final p in widget.trazado) aLatLngGoogle(p)],
        width: 3,
        color: paleta.info,
      ),
  };

  Set<gm.Marker> _marcadores(PaletaCampo paleta, double dpr) {
    final dron = widget.posicionDron;
    if (dron == null) return const {};
    final icono = _bitmaps.de(
      CirculoIconoGoogle(
        icono: Icons.flight_rounded,
        relleno: paleta.acento,
        tinta: paleta.sobreAcento,
        sombra: ColoresCampo.sombraMapa,
      ),
      dpr,
      _repintar,
    );
    if (icono == null) return const {};
    return {
      gm.Marker(
        markerId: const gm.MarkerId('dron'),
        position: aLatLngGoogle(dron),
        icon: icono,
        anchor: const Offset(0.5, 0.5),
        zIndexInt: 2,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final puntos = widget.puntos;
    final inicio = puntos.isEmpty ? centroMapaPorDefecto : centroDe(puntos);
    return conTamanoGoogle(
      () => mapaGoogleCampo(
        paleta: paleta,
        inicial: gm.CameraPosition(
          target: aLatLngGoogle(inicio),
          zoom: zoomGoogle,
        ),
        interactivo: widget.interactivo,
        alCrear: _alCrear,
        alMoverCamara: alMoverCamaraGoogle,
        poligonos: _poligonos(paleta),
        lineas: _lineas(paleta),
        marcadores: _marcadores(paleta, dpr),
      ),
    );
  }
}
