part of 'mapa_lote.dart';

/// [MapaLote] sobre Google Maps: un pin por propiedad en el punto que puso el
/// cliente (el elegido, o todos si no hay elegido, en el rojo de ubicación
/// `paleta.pinUbicacion` y más grande; el resto en ámbar). Encuadra
/// los pines al crearse y se conecta al `AmbitoMapaCampo` que lo contiene
/// (zoom y recentrado a pantalla completa).
class _MapaLoteGoogle extends StatefulWidget {
  const _MapaLoteGoogle({
    required this.lotes,
    required this.seleccionado,
    required this.interactivo,
  });

  final List<Lote> lotes;
  final Lote? seleccionado;
  final bool interactivo;

  static const double _zoomEncuadre = 15;
  static const EdgeInsets _relleno = EdgeInsets.all(40);

  @override
  State<_MapaLoteGoogle> createState() => _MapaLoteGoogleState();
}

class _MapaLoteGoogleState extends State<_MapaLoteGoogle>
    with MotorGoogleCampo<_MapaLoteGoogle> {
  final _bitmaps = CacheBitmapsGoogle();

  /// Lo que queda a la vista al abrir: el pin del elegido o todos.
  List<GeoPunto> get _puntos => [
    for (final l
        in (widget.seleccionado != null
            ? [widget.seleccionado!]
            : widget.lotes))
      l.centro,
  ];

  void _repintar() {
    if (mounted) setState(() {});
  }

  Future<void> _alCrear(gm.GoogleMapController mapa) async {
    alCrearGoogle(mapa);
    await encuadrar(
      _puntos,
      relleno: _MapaLoteGoogle._relleno,
      zoomMaximo: _MapaLoteGoogle._zoomEncuadre,
    );
  }

  Set<gm.Marker> _marcadores(PaletaCampo paleta, double dpr) {
    final elegido = widget.seleccionado;
    final marcadores = <gm.Marker>{};
    for (final l in widget.lotes) {
      final activo = elegido == null || l.id == elegido.id;
      // El punto de la solicitud en el rojo de ubicación (el «aquí es» de
      // Google Maps); las demás propiedades, en el ámbar de acento.
      final pin = PinLugarGoogle(
        color: activo ? paleta.pinUbicacion : paleta.ambar,
        halo: paleta.superficie,
        sombra: paleta.texto.withValues(alpha: 0.3),
        lado: activo ? 48 : 40,
      );
      final icono = _bitmaps.de(pin, dpr, _repintar);
      if (icono == null) continue;
      marcadores.add(
        gm.Marker(
          markerId: gm.MarkerId('lote-${l.id}'),
          position: aLatLngGoogle(l.centro),
          icon: icono,
          anchor: pin.ancla,
          zIndexInt: activo ? 2 : 1,
        ),
      );
    }
    return marcadores;
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final puntos = _puntos;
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
        marcadores: _marcadores(paleta, dpr),
      ),
    );
  }
}
