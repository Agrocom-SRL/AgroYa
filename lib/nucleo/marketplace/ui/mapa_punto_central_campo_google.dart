part of 'mapa_punto_central_campo.dart';

/// El mapa de [MapaPuntoCentralCampo] sobre Google Maps: abre en [inicial] y
/// cada movimiento de la cámara informa el centro nuevo. El pin fijo va
/// encima, como en la versión con `flutter_map`. Se conecta al
/// `AmbitoMapaCampo` que lo contiene (zoom y buscador de lugares).
class _MapaPuntoCentralGoogle extends StatefulWidget {
  const _MapaPuntoCentralGoogle({
    required this.inicial,
    required this.zoomInicial,
    required this.alMover,
  });

  final GeoPunto inicial;
  final double zoomInicial;
  final ValueChanged<GeoPunto> alMover;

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
        marcadores: {?punto},
      );
    });
  }
}
