part of 'mapa_punto_central_campo.dart';

/// El mapa de [MapaPuntoCentralCampo] sobre Google Maps: abre en [inicial],
/// cada movimiento de la cámara informa el centro nuevo, tocar el mapa
/// marca el punto y el marcador ámbar de acento se dibuja en [marcado]. Se
/// conecta al `AmbitoMapaCampo` que lo contiene (zoom y buscador de lugares).
class _MapaPuntoCentralGoogle extends StatefulWidget {
  const _MapaPuntoCentralGoogle({
    required this.inicial,
    required this.zoomInicial,
    required this.alMover,
    required this.marcado,
    required this.alMarcar,
  });

  final GeoPunto inicial;
  final double zoomInicial;
  final ValueChanged<GeoPunto> alMover;
  final GeoPunto? marcado;
  final ValueChanged<GeoPunto>? alMarcar;

  @override
  State<_MapaPuntoCentralGoogle> createState() =>
      _MapaPuntoCentralGoogleState();
}

class _MapaPuntoCentralGoogleState extends State<_MapaPuntoCentralGoogle>
    with MotorGoogleCampo<_MapaPuntoCentralGoogle> {
  final _bitmaps = CacheBitmapsGoogle();

  void _repintar() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    zoomGoogle = widget.zoomInicial;
  }

  void _alMover(gm.CameraPosition posicion) {
    alMoverCamaraGoogle(posicion);
    widget.alMover(
      GeoPunto(posicion.target.latitude, posicion.target.longitude),
    );
  }

  void _alTocar(gm.LatLng p) =>
      widget.alMarcar?.call(GeoPunto(p.latitude, p.longitude));

  /// El marcador ámbar de acento (`paleta.ambar`, con halo de superficie), con la punta sobre el punto marcado.
  gm.Marker? _marcador(PaletaCampo paleta, double dpr) {
    final punto = widget.marcado;
    if (punto == null) return null;
    final pin = PinLugarGoogle(
      color: paleta.ambar,
      halo: paleta.superficie,
      sombra: paleta.texto.withValues(alpha: 0.3),
      lado: MapaPuntoCentralCampo.altoMarcado,
    );
    final icono = _bitmaps.de(pin, dpr, _repintar);
    if (icono == null) return null;
    return gm.Marker(
      markerId: const gm.MarkerId('punto-marcado'),
      position: aLatLngGoogle(punto),
      icon: icono,
      anchor: pin.ancla,
      zIndexInt: 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    // Con el punto «estás aquí», si se pidió con «Usar mi ubicación».
    return conMiUbicacionGoogle(context, (yo) {
      final punto = marcadorMiUbicacionGoogle(
        punto: yo,
        paleta: paleta,
        dpr: dpr,
        bitmaps: _bitmaps,
        alPintar: _repintar,
      );
      return mapaGoogleCampo(
        paleta: paleta,
        inicial: gm.CameraPosition(
          target: aLatLngGoogle(widget.inicial),
          zoom: widget.zoomInicial,
        ),
        interactivo: true,
        alCrear: alCrearGoogle,
        alMoverCamara: _alMover,
        alTocar: widget.alMarcar == null ? null : _alTocar,
        marcadores: {?punto, ?_marcador(paleta, dpr)},
      );
    });
  }
}
