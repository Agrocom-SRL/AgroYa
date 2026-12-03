part of 'mapa_solicitudes.dart';

/// ¿Se puede montar Google Maps? Solo en Android e iOS y fuera de
/// `flutter test`, donde una vista de plataforma no se dibuja.
bool _googleDisponible() {
  if (kIsWeb) return false;
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    return false;
  }
  return !Platform.environment.containsKey('FLUTTER_TEST');
}

const double _zoomInicial = 6.2;
const double _zoomEncuadreMaximo = 11;

/// El mapa de solicitudes sobre Google Maps: los mismos lotes, pines de
/// precio y punto de «mi ubicación» que la versión con `flutter_map`. Los
/// pines son mapas de bits pintados con los tokens de la paleta (Google Maps
/// no dibuja widgets como marcadores) y se reacomodan sin solapes cuando la
/// cámara se detiene en otro zoom. En el tema oscuro, el mapa usa un estilo
/// derivado de la paleta en lugar del velo `map-dim`.
///
/// Se conecta al `AmbitoMapaCampo` que lo contiene como [MotorMapaCampo]:
/// «Usar mi ubicación» y el zoom accesible mueven este mapa. La ubicación del
/// operador solo se dibuja: no sale del dispositivo.
class _MapaSolicitudesGoogle extends StatefulWidget {
  const _MapaSolicitudesGoogle({
    required this.solicitudes,
    required this.seleccionada,
    required this.ahora,
    required this.relleno,
    required this.miUbicacion,
    required this.alSeleccionar,
  });

  /// Solo las que tienen ubicación.
  final List<SolicitudAbierta> solicitudes;
  final int? seleccionada;
  final DateTime ahora;
  final EdgeInsets relleno;
  final LatLng? miUbicacion;
  final ValueChanged<SolicitudAbierta> alSeleccionar;

  @override
  State<_MapaSolicitudesGoogle> createState() => _MapaSolicitudesGoogleState();
}

class _MapaSolicitudesGoogleState extends State<_MapaSolicitudesGoogle>
    implements MotorMapaCampo {
  gm.GoogleMapController? _mapa;
  MapaControladoCampo? _ambito;
  ValueChanged<double>? _avisoZoom;

  /// Zoom de la cámara y zoom con el que se acomodaron los pines (cambia al
  /// detenerse la cámara, no en cada cuadro del gesto).
  double _zoom = _zoomInicial;
  double _zoomPines = _zoomInicial;

  final _bitmaps = <String, gm.BitmapDescriptor>{};
  final _pintando = <String>{};

  @override
  set alCambiarZoom(ValueChanged<double>? aviso) {
    _avisoZoom = aviso;
    if (aviso != null && _mapa != null) aviso(_zoom);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ambito = AmbitoMapaCampo.de(context);
    if (identical(ambito, _ambito)) return;
    _ambito?.desvincularMotor(this);
    _ambito = ambito;
    ambito?.vincularMotor(this);
  }

  @override
  void didUpdateWidget(_MapaSolicitudesGoogle anterior) {
    super.didUpdateWidget(anterior);
    // Como el encuadre de la versión con `flutter_map`: solo cuando se pasa a
    // tener dos o más puntos; filtrar no mueve la vista de quien mira.
    if (anterior.solicitudes.length < 2 && widget.solicitudes.length >= 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _encuadrar());
    }
  }

  @override
  void dispose() {
    _ambito?.desvincularMotor(this);
    super.dispose();
  }

  @override
  void moverA(GeoPunto centro, double zoom, {required bool animado}) {
    final cambio = gm.CameraUpdate.newLatLngZoom(
      gm.LatLng(centro.latitud, centro.longitud),
      zoom,
    );
    animado ? _mapa?.animateCamera(cambio) : _mapa?.moveCamera(cambio);
  }

  @override
  void zoomA(double zoom, {required bool animado}) {
    final cambio = gm.CameraUpdate.zoomTo(zoom);
    animado ? _mapa?.animateCamera(cambio) : _mapa?.moveCamera(cambio);
  }

  Future<void> _alCrear(gm.GoogleMapController mapa) async {
    _mapa = mapa;
    _avisoZoom?.call(_zoom);
    await _encuadrar();
  }

  /// Encuadra todos los puntos dentro del relleno, sin acercar más de 11.
  Future<void> _encuadrar() async {
    final mapa = _mapa;
    final s = widget.solicitudes;
    if (mapa == null || s.length < 2 || !mounted) return;
    var sur = 90.0, norte = -90.0, oeste = 180.0, este = -180.0;
    for (final x in s) {
      final p = x.ubicacion!;
      sur = math.min(sur, p.latitud);
      norte = math.max(norte, p.latitud);
      oeste = math.min(oeste, p.longitud);
      este = math.max(este, p.longitud);
    }
    try {
      await mapa.moveCamera(
        gm.CameraUpdate.newLatLngBounds(
          gm.LatLngBounds(
            southwest: gm.LatLng(sur, oeste),
            northeast: gm.LatLng(norte, este),
          ),
          0,
        ),
      );
      if (await mapa.getZoomLevel() > _zoomEncuadreMaximo) {
        await mapa.moveCamera(gm.CameraUpdate.zoomTo(_zoomEncuadreMaximo));
      }
    } on Object {
      // El mapa todavía no tiene tamaño: se queda en el centro inicial.
    }
  }

  void _alMoverCamara(gm.CameraPosition posicion) {
    _zoom = posicion.zoom;
    _avisoZoom?.call(_zoom);
  }

  void _alDetenerCamara() {
    if ((_zoom - _zoomPines).abs() < 0.01) return;
    setState(() => _zoomPines = _zoom);
  }

  /// El mapa de bits de [pin]; si todavía no está, lo pinta y vuelve a
  /// construir al terminar.
  gm.BitmapDescriptor? _bitmap(_Dibujo pin, double dpr) {
    final clave = '${pin.clave}|$dpr';
    final hecho = _bitmaps[clave];
    if (hecho != null || _pintando.contains(clave)) return hecho;
    _pintando.add(clave);
    pin.pintar(dpr).then((b) {
      _pintando.remove(clave);
      if (mounted) setState(() => _bitmaps[clave] = b);
    });
    return null;
  }

  Set<gm.Marker> _marcadores(PaletaCampo paleta, double dpr) {
    final marcadores = <gm.Marker>{};
    final escala = 256 * math.pow(2, _zoomPines).toDouble();
    final colocados = <Rect>[];
    for (final s in widget.solicitudes) {
      final u = s.ubicacion!;
      // Mismo acomodo que la capa de `flutter_map`: la pastilla que tapa a
      // otra ya colocada baja un paso hasta quedar libre.
      final base = _proyectar(u.latitud, u.longitud, escala);
      var desplazado = base;
      Rect caja() => Rect.fromCenter(
        center: desplazado,
        width: _anchoPastilla,
        height: _altoPastilla,
      );
      var intentos = 0;
      while (colocados.any((c) => c.overlaps(caja())) &&
          intentos < _maxIntentos) {
        intentos++;
        desplazado = base + Offset(0, intentos * _altoPastilla);
      }
      colocados.add(caja());
      final activo = s.id == widget.seleccionada;
      final icono = _bitmap(
        _Pin.de(
          s,
          paleta: paleta,
          activo: activo,
          hoy: venceHoy(s, widget.ahora),
          atencion: pideAtencion(s, widget.ahora),
        ),
        dpr,
      );
      if (icono == null) continue;
      marcadores.add(
        gm.Marker(
          markerId: gm.MarkerId('pin-${s.id}'),
          position: intentos == 0
              ? gm.LatLng(u.latitud, u.longitud)
              : _desproyectar(desplazado, escala),
          icon: icono,
          anchor: const Offset(0.5, 0.5),
          zIndexInt: activo ? 3 : 2,
          consumeTapEvents: true,
          onTap: () => widget.alSeleccionar(s),
        ),
      );
    }
    final yo = widget.miUbicacion;
    if (yo != null) {
      final punto = _bitmap(_PuntoUbicacion(paleta), dpr);
      if (punto != null) {
        marcadores.add(
          gm.Marker(
            markerId: const gm.MarkerId('mi-ubicacion'),
            position: gm.LatLng(yo.latitude, yo.longitude),
            icon: punto,
            anchor: const Offset(0.5, 0.5),
            zIndexInt: 1,
          ),
        );
      }
    }
    return marcadores;
  }

  Set<gm.Polygon> _lotes(PaletaCampo paleta) => {
    for (final s in widget.solicitudes)
      _lote(
        s,
        paleta,
        pideAtencion(s, widget.ahora),
        s.id == widget.seleccionada,
      ),
  };

  gm.Polygon _lote(
    SolicitudAbierta s,
    PaletaCampo paleta,
    bool atencion,
    bool activa,
  ) {
    final color = atencion ? paleta.ambar : paleta.acento;
    final puntos = s.terreno != null && s.terreno!.poligono.length >= 3
        ? [
            for (final p in s.terreno!.poligono)
              gm.LatLng(p.latitud, p.longitud),
          ]
        : [
            for (final p in MapaSolicitudes._huella(
              s.ubicacion!,
              s.hectareas.toDouble(),
            ))
              gm.LatLng(p.latitude, p.longitude),
          ];
    return gm.Polygon(
      polygonId: gm.PolygonId('lote-${s.id}'),
      points: puntos,
      fillColor: color.withValues(alpha: activa ? 0.38 : 0.22),
      strokeColor: color,
      strokeWidth: activa ? 4 : 2,
      zIndex: activa ? 1 : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ColoredBox(
      color: ConfiguracionMapa.fondo(paleta),
      child: gm.GoogleMap(
        initialCameraPosition: gm.CameraPosition(
          target: gm.LatLng(
            _centroSantaCruz.latitude,
            _centroSantaCruz.longitude,
          ),
          zoom: _zoomInicial,
        ),
        onMapCreated: _alCrear,
        onCameraMove: _alMoverCamara,
        onCameraIdle: _alDetenerCamara,
        style: _estiloMapa(paleta),
        padding: widget.relleno,
        minMaxZoomPreference: const gm.MinMaxZoomPreference(
          AmbitoMapaCampo.zoomMinimo,
          AmbitoMapaCampo.zoomMaximo,
        ),
        rotateGesturesEnabled: false,
        tiltGesturesEnabled: false,
        zoomControlsEnabled: false,
        myLocationEnabled: false,
        myLocationButtonEnabled: false,
        mapToolbarEnabled: false,
        compassEnabled: false,
        indoorViewEnabled: false,
        buildingsEnabled: false,
        trafficEnabled: false,
        gestureRecognizers: {
          Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
        },
        polygons: _lotes(paleta),
        markers: _marcadores(paleta, dpr),
      ),
    );
  }
}

/// Proyección Web Mercator a píxeles lógicos del mundo con [escala]
/// (256·2^zoom): la misma que usa Google Maps para ubicar los pines.
Offset _proyectar(double latitud, double longitud, double escala) {
  final seno = math.sin(latitud * math.pi / 180).clamp(-0.9999, 0.9999);
  return Offset(
    (longitud + 180) / 360 * escala,
    (0.5 - math.log((1 + seno) / (1 - seno)) / (4 * math.pi)) * escala,
  );
}

gm.LatLng _desproyectar(Offset punto, double escala) {
  final n = math.pi - 2 * math.pi * punto.dy / escala;
  return gm.LatLng(
    180 / math.pi * math.atan(0.5 * (math.exp(n) - math.exp(-n))),
    punto.dx / escala * 360 - 180,
  );
}

/// Estilo del mapa según la paleta: sin lugares de interés ni transporte
/// (solo distraen del lote) y, en el tema oscuro, con los colores de la
/// paleta para que los pines se lean igual que sobre el velo `map-dim`.
String _estiloMapa(PaletaCampo paleta) {
  String hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  String regla(String? tipo, String? elemento, String estilo) =>
      '{${tipo == null ? '' : '"featureType":"$tipo",'}'
      '${elemento == null ? '' : '"elementType":"$elemento",'}'
      '"stylers":[$estilo]}';
  final reglas = [
    regla('poi', null, '{"visibility":"off"}'),
    regla('transit', null, '{"visibility":"off"}'),
  ];
  if (paleta.brillo == Brightness.dark) {
    final fondo = hex(ConfiguracionMapa.fondo(paleta));
    reglas.addAll([
      regla(null, 'geometry', '{"color":"$fondo"}'),
      regla(
        null,
        'labels.text.fill',
        '{"color":"${hex(paleta.textoSecundario)}"}',
      ),
      regla(null, 'labels.text.stroke', '{"color":"$fondo"}'),
      regla('road', 'geometry', '{"color":"${hex(paleta.superficie)}"}'),
      regla('water', 'geometry', '{"color":"${hex(paleta.fondo)}"}'),
      regla(
        'administrative',
        'geometry.stroke',
        '{"color":"${hex(paleta.borde)}"}',
      ),
    ]);
  }
  return '[${reglas.join(',')}]';
}

/// Algo que se pinta como mapa de bits de un marcador.
abstract class _Dibujo {
  /// Identifica el dibujo para no pintarlo dos veces.
  String get clave;

  Future<gm.BitmapDescriptor> pintar(double dpr);

  static Future<gm.BitmapDescriptor> aBitmap(
    Size tamano,
    double dpr,
    void Function(Canvas canvas) dibujar,
  ) async {
    final grabadora = ui.PictureRecorder();
    final canvas = Canvas(grabadora)..scale(dpr);
    dibujar(canvas);
    final imagen = await grabadora.endRecording().toImage(
      (tamano.width * dpr).ceil(),
      (tamano.height * dpr).ceil(),
    );
    final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
    imagen.dispose();
    return gm.BitmapDescriptor.bytes(
      datos!.buffer.asUint8List(),
      imagePixelRatio: dpr,
    );
  }
}

/// La pastilla de precio, igual que `_Marcador`: verde o ámbar, cifra mono
/// de 13, ícono de urgente o de negociación propia, «· hoy» si vence hoy; la
/// elegida 1,15 veces más grande y con anillo grueso del color del texto.
class _Pin implements _Dibujo {
  const _Pin({
    required this.texto,
    required this.icono,
    required this.fondo,
    required this.tinta,
    required this.borde,
    required this.activo,
  });

  factory _Pin.de(
    SolicitudAbierta s, {
    required PaletaCampo paleta,
    required bool activo,
    required bool hoy,
    required bool atencion,
  }) {
    final propia = s.miNegociacion == MiNegociacion.vigente;
    return _Pin(
      texto:
          '${FormatoMarketplace.bs(s.precioHaPropuesto)}${hoy ? ' · hoy' : ''}',
      icono: s.urgente
          ? Icons.priority_high_rounded
          : propia
          ? Icons.handshake_rounded
          : null,
      fondo: atencion ? paleta.ambar : paleta.acento,
      tinta: atencion ? paleta.sobreAmbar : paleta.sobreAcento,
      borde: activo ? paleta.texto : paleta.superficie,
      activo: activo,
    );
  }

  final String texto;
  final IconData? icono;
  final Color fondo;
  final Color tinta;
  final Color borde;
  final bool activo;

  static const double _margen = 8;

  @override
  String get clave =>
      'pin|$texto|${icono?.codePoint}|${fondo.toARGB32()}|'
      '${tinta.toARGB32()}|${borde.toARGB32()}|$activo';

  @override
  Future<gm.BitmapDescriptor> pintar(double dpr) {
    final texto = TextPainter(
      text: TextSpan(
        text: this.texto,
        style: TipografiaCampo.cifraSecundaria.copyWith(
          fontWeight: FontWeight.w700,
          color: tinta,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    final glifo = icono == null
        ? null
        : (TextPainter(
            text: TextSpan(
              text: String.fromCharCode(icono!.codePoint),
              style: TextStyle(
                fontFamily: icono!.fontFamily,
                package: icono!.fontPackage,
                fontSize: 13,
                height: 1,
                color: tinta,
              ),
            ),
            textDirection: TextDirection.ltr,
            textScaler: TextScaler.noScaling,
          )..layout());
    final anchoContenido =
        (glifo == null ? 0 : glifo.width + EspaciadoCampo.xs) + texto.width;
    final altoContenido = math.max(texto.height, glifo?.height ?? 0);
    final caja = Size(
      anchoContenido + 2 * EspaciadoCampo.s,
      altoContenido + 2 * EspaciadoCampo.xs,
    );
    final escala = activo ? _Marcador._escalaActivo : 1.0;
    final total = Size(
      caja.width * escala + 2 * _margen,
      caja.height * escala + 2 * _margen,
    );
    final anchoBorde = activo ? 2.5 : 1.5;
    return _Dibujo.aBitmap(total, dpr, (canvas) {
      canvas
        ..translate(total.width / 2, total.height / 2)
        ..scale(escala)
        ..translate(-caja.width / 2, -caja.height / 2);
      final forma = RRect.fromRectAndRadius(
        Offset.zero & caja,
        const Radius.circular(RadioCampo.capsula),
      );
      canvas
        ..drawRRect(
          forma,
          Paint()
            ..color = ColoresCampo.sombraPastilla
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        )
        ..drawRRect(forma, Paint()..color = fondo)
        ..drawRRect(
          forma.deflate(anchoBorde / 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = anchoBorde
            ..color = borde,
        );
      var x = EspaciadoCampo.s;
      if (glifo != null) {
        glifo.paint(canvas, Offset(x, (caja.height - glifo.height) / 2));
        x += glifo.width + EspaciadoCampo.xs;
      }
      texto.paint(canvas, Offset(x, (caja.height - texto.height) / 2));
    });
  }
}

/// El punto de «mi ubicación»: el mismo círculo de radio 9 en `rellenoInfo`
/// con anillo de la superficie.
class _PuntoUbicacion implements _Dibujo {
  const _PuntoUbicacion(this.paleta);

  final PaletaCampo paleta;

  static const double _radio = 9;
  static const double _anillo = 3;

  @override
  String get clave =>
      'yo|${paleta.rellenoInfo.toARGB32()}|${paleta.superficie.toARGB32()}';

  @override
  Future<gm.BitmapDescriptor> pintar(double dpr) {
    const lado = 2 * (_radio + _anillo);
    return _Dibujo.aBitmap(const Size.square(lado), dpr, (canvas) {
      const centro = Offset(lado / 2, lado / 2);
      canvas
        ..drawCircle(centro, _radio, Paint()..color = paleta.rellenoInfo)
        ..drawCircle(
          centro,
          _radio,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = _anillo
            ..color = paleta.superficie,
        );
    });
  }
}
