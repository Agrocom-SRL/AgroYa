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
    return mapaGoogleCampo(
      paleta: context.paleta,
      inicial: gm.CameraPosition(
        target: aLatLngGoogle(widget.inicial),
        zoom: widget.zoomInicial,
      ),
      interactivo: true,
      alCrear: alCrearGoogle,
      alMoverCamara: _alMover,
    );
  }
}
