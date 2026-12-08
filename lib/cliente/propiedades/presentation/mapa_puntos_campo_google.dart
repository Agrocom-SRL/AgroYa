part of 'mapa_puntos_campo.dart';

/// [MapaPuntosCampo] sobre Google Maps: los mismos pines (el elegido más
/// grande y en el acento) como mapas de bits, el mismo encuadre y el mismo
/// centrado del elegido. Se conecta al `AmbitoMapaCampo` que lo contiene.
class _MapaPuntosGoogle extends StatefulWidget {
  const _MapaPuntosGoogle({
    required this.puntos,
    required this.seleccionado,
    required this.alTocar,
    required this.interactivo,
    required this.relleno,
  });

  final List<PuntoMapaCampo> puntos;
  final String? seleccionado;
  final ValueChanged<PuntoMapaCampo>? alTocar;
  final bool interactivo;
  final EdgeInsets relleno;

  @override
  State<_MapaPuntosGoogle> createState() => _MapaPuntosGoogleState();
}

class _MapaPuntosGoogleState extends State<_MapaPuntosGoogle>
    with MotorGoogleCampo<_MapaPuntosGoogle> {
  final _bitmaps = CacheBitmapsGoogle();

  static const _zoomMaximo = _MapaPuntosCampoState._zoomMaximo;

  @override
  void initState() {
    super.initState();
    zoomGoogle = widget.puntos.isEmpty ? 9 : _zoomMaximo;
  }

  PuntoMapaCampo? get _elegido {
    for (final p in widget.puntos) {
      if (p.id == widget.seleccionado) return p;
    }
    return null;
  }

  void _repintar() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(_MapaPuntosGoogle anterior) {
    super.didUpdateWidget(anterior);
    // Un mapa que se pinta antes de tener puntos (mientras cargan) se
    // encuadra cuando llegan, como si hubiera nacido con ellos.
    if (anterior.puntos.isEmpty && widget.puntos.isNotEmpty) {
      _encuadrar();
      return;
    }
    final elegido = _elegido;
    if (elegido != null && widget.seleccionado != anterior.seleccionado) {
      moverA(
        elegido.punto,
        zoomGoogle,
        animado: !MovimientoCampo.reducido(context),
      );
    }
  }

  /// Centra el elegido o, si no hay, encuadra todos los puntos.
  Future<void> _encuadrar() async {
    final puntos = widget.puntos;
    if (puntos.isEmpty) return;
    final elegido = _elegido;
    if (elegido != null || puntos.length == 1) {
      moverA((elegido ?? puntos.first).punto, _zoomMaximo, animado: false);
      return;
    }
    await encuadrar(
      [for (final p in puntos) p.punto],
      relleno: widget.relleno,
      zoomMaximo: _zoomMaximo,
    );
  }

  Future<void> _alCrear(gm.GoogleMapController mapa) async {
    alCrearGoogle(mapa);
    if (widget.puntos.length > 1 && _elegido == null) await _encuadrar();
  }

  Set<gm.Marker> _marcadores(PaletaCampo paleta, double dpr, GeoPunto? yo) {
    final alTocar = widget.alTocar;
    final marcadores = <gm.Marker>{};
    for (final p in widget.puntos) {
      final activo = p.id == widget.seleccionado;
      final pin = PinLugarGoogle(
        color: activo ? paleta.acentoTexto : paleta.cabecera,
        sombra: paleta.texto.withValues(alpha: 0.3),
        lado: activo ? 44 : 34,
      );
      final icono = _bitmaps.de(pin, dpr, _repintar);
      if (icono == null) continue;
      marcadores.add(
        gm.Marker(
          markerId: gm.MarkerId('pin-${p.id}'),
          position: aLatLngGoogle(p.punto),
          icon: icono,
          anchor: pin.ancla,
          zIndexInt: activo ? 2 : 1,
          consumeTapEvents: true,
          onTap: alTocar == null
              ? null
              : () {
                  HapticaCampo.seleccion();
                  alTocar(p);
                },
        ),
      );
    }
    final punto = marcadorMiUbicacionGoogle(
      punto: yo,
      paleta: paleta,
      dpr: dpr,
      bitmaps: _bitmaps,
      alPintar: _repintar,
    );
    if (punto != null) marcadores.add(punto);
    return marcadores;
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final puntos = widget.puntos;
    final centro =
        _elegido?.punto ??
        (puntos.isEmpty
            ? MapaPuntosCampo.centroPorDefecto
            : puntos.first.punto);
    return conTamanoGoogle(
      // Con el punto «estás aquí», si se pidió con «Usar mi ubicación».
      () => conMiUbicacionGoogle(
        context,
        (yo) => mapaGoogleCampo(
          paleta: paleta,
          inicial: gm.CameraPosition(
            target: aLatLngGoogle(centro),
            zoom: puntos.isEmpty ? 9 : _zoomMaximo,
          ),
          interactivo: widget.interactivo,
          alCrear: _alCrear,
          alMoverCamara: alMoverCamaraGoogle,
          marcadores: _marcadores(paleta, dpr, yo),
        ),
      ),
    );
  }
}
