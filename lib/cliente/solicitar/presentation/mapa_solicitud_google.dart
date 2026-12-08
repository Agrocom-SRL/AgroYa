part of 'mapa_solicitud.dart';

/// [MapaSolicitud] sobre Google Maps: los mismos pines de las propiedades
/// (la elegida en verde de marca, el resto en gris y apagados mientras se
/// marca), el punto de la propiedad nueva y el mismo encuadre. Al cambiar
/// de propiedad la cámara se desplaza a ella; con «reducir movimiento», de
/// golpe.
class _MapaSolicitudGoogle extends StatefulWidget {
  const _MapaSolicitudGoogle({
    required this.lotes,
    required this.elegido,
    required this.ubicacion,
    required this.marcando,
    required this.editable,
    required this.puntosDeEncuadre,
    required this.relleno,
    required this.alSeleccionar,
    required this.alMarcar,
  });

  final List<Lote> lotes;

  /// La propiedad elegida (nula mientras se marca un punto).
  final Lote? elegido;
  final GeoPunto? ubicacion;
  final bool marcando;
  final bool editable;

  /// Lo que tiene que quedar a la vista: la propiedad elegida o todas.
  final List<GeoPunto> puntosDeEncuadre;
  final EdgeInsets relleno;
  final ValueChanged<Lote>? alSeleccionar;
  final ValueChanged<GeoPunto>? alMarcar;

  static const double _zoomEncuadre = 16.5;

  @override
  State<_MapaSolicitudGoogle> createState() => _MapaSolicitudGoogleState();
}

class _MapaSolicitudGoogleState extends State<_MapaSolicitudGoogle>
    with MotorGoogleCampo<_MapaSolicitudGoogle> {
  final _bitmaps = CacheBitmapsGoogle();

  @override
  void initState() {
    super.initState();
    zoomGoogle = widget.ubicacion != null ? 14 : 9;
  }

  void _repintar() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(_MapaSolicitudGoogle anterior) {
    super.didUpdateWidget(anterior);
    final cambioLote = widget.elegido?.id != anterior.elegido?.id;
    final puntos = widget.puntosDeEncuadre;
    if (cambioLote && !widget.marcando && puntos.isNotEmpty) {
      encuadrar(
        puntos,
        relleno: widget.relleno,
        zoomMaximo: _MapaSolicitudGoogle._zoomEncuadre,
        animado: !MovimientoCampo.reducido(context),
      );
    }
  }

  Future<void> _alCrear(gm.GoogleMapController mapa) async {
    alCrearGoogle(mapa);
    if (widget.ubicacion == null && widget.puntosDeEncuadre.length > 1) {
      await encuadrar(
        widget.puntosDeEncuadre,
        relleno: widget.relleno,
        zoomMaximo: _MapaSolicitudGoogle._zoomEncuadre,
      );
    }
  }

  void _alTocar(gm.LatLng punto) {
    if (!widget.marcando) return;
    HapticaCampo.seleccion();
    widget.alMarcar?.call(GeoPunto(punto.latitude, punto.longitude));
  }

  gm.Marker? _marcador({
    required String id,
    required GeoPunto punto,
    required PinLugarGoogle pin,
    required double dpr,
    VoidCallback? alToque,
  }) {
    final icono = _bitmaps.de(pin, dpr, _repintar);
    if (icono == null) return null;
    return gm.Marker(
      markerId: gm.MarkerId(id),
      position: aLatLngGoogle(punto),
      icon: icono,
      anchor: pin.ancla,
      zIndexInt: alToque == null ? 2 : 1,
      // Mientras se marca, el toque sobre un pin apagado no hace nada.
      consumeTapEvents: true,
      onTap: alToque,
    );
  }

  Set<gm.Marker> _marcadores(PaletaCampo paleta, double dpr) {
    final sombra = paleta.texto.withValues(alpha: 0.3);
    final ubicacion = widget.ubicacion;
    return {
      for (final l in widget.lotes)
        ?_marcador(
          id: 'pin-lote-${l.id}',
          punto: l.centro,
          dpr: dpr,
          pin: PinLugarGoogle(
            color: l.id == widget.elegido?.id
                ? paleta.acentoTexto
                : paleta.textoSecundario.withValues(
                    alpha: widget.marcando ? 0.5 : 1,
                  ),
            sombra: sombra,
            lado: l.id == widget.elegido?.id ? 48 : 40,
          ),
          alToque: widget.marcando
              ? null
              : () {
                  HapticaCampo.seleccion();
                  widget.alSeleccionar?.call(l);
                },
        ),
      if (ubicacion != null)
        ?_marcador(
          id: 'pin-nuevo',
          punto: ubicacion,
          dpr: dpr,
          pin: PinLugarGoogle(
            color: paleta.acentoTexto,
            sombra: sombra,
            lado: 48,
          ),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final ubicacion = widget.ubicacion;
    return conTamanoGoogle(
      () => mapaGoogleCampo(
        paleta: paleta,
        inicial: gm.CameraPosition(
          target: aLatLngGoogle(ubicacion ?? centroMapaPorDefecto),
          zoom: ubicacion != null ? 14 : 9,
        ),
        interactivo: widget.editable,
        alCrear: _alCrear,
        alMoverCamara: alMoverCamaraGoogle,
        alTocar: widget.editable ? _alTocar : null,
        marcadores: _marcadores(paleta, dpr),
      ),
    );
  }
}
