import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import '../../ui/paleta_campo.dart';
import '../dominio/geo.dart';
import 'ambito_mapa_campo.dart';
import 'capa_mapa_campo.dart';
import 'configuracion_mapa.dart';

/// Piezas comunes de los mapas sobre Google Maps: la cámara, el estilo
/// derivado de la paleta, los marcadores pintados como mapas de bits y la
/// conexión con el `AmbitoMapaCampo` (zoom y «mi ubicación»). Cada mapa
/// (`MapaLote`, `MapaPuntosCampo`, `MapaPuntoCentralCampo`, `MapaSolicitud`,
/// `MapaSolicitudes`) arma su versión de Google con ellas.

/// Centro del área agrícola de Santa Cruz, para un mapa sin puntos.
const GeoPunto centroMapaPorDefecto = GeoPunto(-17.2, -62.65);

gm.LatLng aLatLngGoogle(GeoPunto p) => gm.LatLng(p.latitud, p.longitud);

/// Proyección Web Mercator a píxeles lógicos del mundo con [escala]
/// (256·2^zoom): la misma que usa Google Maps para ubicar los marcadores.
Offset proyectarMercator(double latitud, double longitud, double escala) {
  final seno = math.sin(latitud * math.pi / 180).clamp(-0.9999, 0.9999);
  return Offset(
    (longitud + 180) / 360 * escala,
    (0.5 - math.log((1 + seno) / (1 - seno)) / (4 * math.pi)) * escala,
  );
}

/// Inversa de [proyectarMercator].
gm.LatLng desproyectarMercator(Offset punto, double escala) {
  final n = math.pi - 2 * math.pi * punto.dy / escala;
  return gm.LatLng(
    180 / math.pi * math.atan(0.5 * (math.exp(n) - math.exp(-n))),
    punto.dx / escala * 360 - 180,
  );
}

/// La cámara que deja a la vista todos los [puntos] dentro de [relleno] en
/// un mapa de [tamano], sin acercar más de [zoomMaximo]. Un solo punto queda
/// al centro con [zoomMaximo]. La cuenta se hace aquí (no con
/// `newLatLngBounds`, que solo admite un margen igual en los cuatro lados) y
/// corrige el centro por [rellenoCamara], el `padding` del `GoogleMap`: la
/// cámara centra en la zona que él deja libre. Nula sin puntos o sin tamaño.
({gm.LatLng centro, double zoom})? camaraParaEncuadrar({
  required List<GeoPunto> puntos,
  required Size tamano,
  required EdgeInsets relleno,
  required double zoomMaximo,
  EdgeInsets rellenoCamara = EdgeInsets.zero,
}) {
  if (puntos.isEmpty || tamano.isEmpty) return null;
  var sur = 90.0, norte = -90.0, oeste = 180.0, este = -180.0;
  for (final p in puntos) {
    sur = math.min(sur, p.latitud);
    norte = math.max(norte, p.latitud);
    oeste = math.min(oeste, p.longitud);
    este = math.max(este, p.longitud);
  }
  final ancho = math.max(1.0, tamano.width - relleno.horizontal);
  final alto = math.max(1.0, tamano.height - relleno.vertical);
  // A zoom 0 el mundo mide 256 puntos.
  final so = proyectarMercator(sur, oeste, 256);
  final ne = proyectarMercator(norte, este, 256);
  final dx = math.max((ne.dx - so.dx).abs(), 1e-9);
  final dy = math.max((so.dy - ne.dy).abs(), 1e-9);
  final zoom = (math.log(math.min(ancho / dx, alto / dy)) / math.ln2)
      .clamp(AmbitoMapaCampo.zoomMinimo, zoomMaximo)
      .toDouble();
  final escala = 256 * math.pow(2, zoom).toDouble();
  final centroPuntos = Offset.lerp(
    proyectarMercator(sur, oeste, escala),
    proyectarMercator(norte, este, escala),
    0.5,
  )!;
  // Centro de la zona de encuadre menos centro de la zona de la cámara.
  final desfase = Offset(
    (relleno.left - relleno.right - rellenoCamara.left + rellenoCamara.right) /
        2,
    (relleno.top - relleno.bottom - rellenoCamara.top + rellenoCamara.bottom) /
        2,
  );
  return (
    centro: desproyectarMercator(centroPuntos - desfase, escala),
    zoom: zoom,
  );
}

/// Algo que se pinta como mapa de bits de un marcador (Google Maps no
/// dibuja widgets como marcadores).
abstract class DibujoMapaGoogle {
  /// Identifica el dibujo para no pintarlo dos veces.
  String get clave;

  Future<gm.BitmapDescriptor> pintar(double dpr);

  /// Graba [dibujar] en un lienzo de [tamano] lógico a [dpr] y lo entrega
  /// como mapa de bits de marcador.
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

/// Pin de un lugar (el ícono `location_on` de los mapas de `flutter_map`):
/// la punta queda sobre el punto con [ancla], con la sombra suave del texto.
class PinLugarGoogle implements DibujoMapaGoogle {
  const PinLugarGoogle({
    required this.color,
    required this.sombra,
    required this.lado,
  });

  final Color color;
  final Color sombra;

  /// Lado del ícono.
  final double lado;

  static const double _margen = 8;

  /// La punta del ícono está a 22/24 de su alto.
  static const double _punta = 22 / 24;

  /// El punto del mapa de bits que va sobre la coordenada.
  Offset get ancla =>
      Offset(0.5, (_margen + lado * _punta) / (lado + 2 * _margen));

  @override
  String get clave =>
      'lugar|${color.toARGB32()}|${sombra.toARGB32()}|'
      '${lado.toStringAsFixed(1)}';

  @override
  Future<gm.BitmapDescriptor> pintar(double dpr) {
    const icono = Icons.location_on_rounded;
    final glifo = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icono.codePoint),
        style: TextStyle(
          fontFamily: icono.fontFamily,
          package: icono.fontPackage,
          fontSize: lado,
          height: 1,
          color: color,
          shadows: [
            Shadow(color: sombra, blurRadius: 6, offset: const Offset(0, 2)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    final total = Size.square(lado + 2 * _margen);
    return DibujoMapaGoogle.aBitmap(total, dpr, (canvas) {
      glifo.paint(canvas, const Offset(_margen, _margen));
    });
  }
}

/// Círculo con un ícono al centro (la posición del dron en `MapaLote`):
/// relleno, anillo y sombra como su versión con widgets.
class CirculoIconoGoogle implements DibujoMapaGoogle {
  const CirculoIconoGoogle({
    required this.icono,
    required this.relleno,
    required this.tinta,
    required this.sombra,
    this.diametro = 44,
    this.tamanoIcono = 24,
    this.anillo = 2,
  });

  final IconData icono;
  final Color relleno;
  final Color tinta;
  final Color sombra;
  final double diametro;
  final double tamanoIcono;
  final double anillo;

  static const double _margen = 8;

  @override
  String get clave =>
      'circulo|${icono.codePoint}|${relleno.toARGB32()}|${tinta.toARGB32()}|'
      '${sombra.toARGB32()}|$diametro|$tamanoIcono|$anillo';

  @override
  Future<gm.BitmapDescriptor> pintar(double dpr) {
    final glifo = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icono.codePoint),
        style: TextStyle(
          fontFamily: icono.fontFamily,
          package: icono.fontPackage,
          fontSize: tamanoIcono,
          height: 1,
          color: tinta,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    final lado = diametro + 2 * _margen;
    return DibujoMapaGoogle.aBitmap(Size.square(lado), dpr, (canvas) {
      final centro = Offset(lado / 2, lado / 2);
      final radio = diametro / 2;
      canvas
        ..drawCircle(
          centro,
          radio,
          Paint()
            ..color = sombra
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        )
        ..drawCircle(centro, radio, Paint()..color = relleno)
        ..drawCircle(
          centro,
          radio - anillo / 2,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = anillo
            ..color = tinta,
        );
      glifo.paint(canvas, centro - Offset(glifo.width / 2, glifo.height / 2));
    });
  }
}

/// El punto «estás aquí» de «Usar mi ubicación»: círculo de 9 en
/// `rellenoInfo` con anillo de 3 en `superficie` (el mismo de
/// `CapaMiUbicacionCampo` en `flutter_map`).
class PuntoMiUbicacionGoogle implements DibujoMapaGoogle {
  const PuntoMiUbicacionGoogle(this.paleta);

  final PaletaCampo paleta;

  static const double radio = 9;
  static const double anillo = 3;

  @override
  String get clave =>
      'yo|${paleta.rellenoInfo.toARGB32()}|${paleta.superficie.toARGB32()}';

  @override
  Future<gm.BitmapDescriptor> pintar(double dpr) {
    const lado = 2 * (radio + anillo);
    return DibujoMapaGoogle.aBitmap(const Size.square(lado), dpr, (canvas) {
      const centro = Offset(lado / 2, lado / 2);
      canvas
        ..drawCircle(centro, radio, Paint()..color = paleta.rellenoInfo)
        ..drawCircle(
          centro,
          radio,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = anillo
            ..color = paleta.superficie,
        );
    });
  }
}

/// El marcador de [punto] con [PuntoMiUbicacionGoogle], o nulo si no hay
/// punto o su mapa de bits todavía se está pintando (entonces [alPintar]
/// vuelve a construir el mapa).
gm.Marker? marcadorMiUbicacionGoogle({
  required GeoPunto? punto,
  required PaletaCampo paleta,
  required double dpr,
  required CacheBitmapsGoogle bitmaps,
  required VoidCallback alPintar,
}) {
  if (punto == null) return null;
  final icono = bitmaps.de(PuntoMiUbicacionGoogle(paleta), dpr, alPintar);
  if (icono == null) return null;
  return gm.Marker(
    markerId: const gm.MarkerId('mi-ubicacion'),
    position: aLatLngGoogle(punto),
    icon: icono,
    anchor: const Offset(0.5, 0.5),
    zIndexInt: 0,
  );
}

/// Construye [mapa] con el punto «estás aquí» del `AmbitoMapaCampo` que lo
/// contiene (nulo fuera de uno o si no se pidió), y lo vuelve a construir
/// cuando cambia.
Widget conMiUbicacionGoogle(
  BuildContext context,
  Widget Function(GeoPunto? yo) mapa,
) {
  final ambito = AmbitoMapaCampo.de(context);
  if (ambito == null) return mapa(null);
  return ValueListenableBuilder<GeoPunto?>(
    valueListenable: ambito.miUbicacion,
    builder: (context, yo, _) => mapa(yo),
  );
}

/// Mapas de bits ya pintados de un mapa. [de] devuelve el de un dibujo o,
/// si todavía no está, lo pinta y llama a `alPintar` al terminar (el mapa se
/// vuelve a construir con él).
class CacheBitmapsGoogle {
  final _hechos = <String, gm.BitmapDescriptor>{};
  final _pintando = <String>{};

  gm.BitmapDescriptor? de(
    DibujoMapaGoogle dibujo,
    double dpr,
    VoidCallback alPintar,
  ) {
    final clave = '${dibujo.clave}|$dpr';
    final hecho = _hechos[clave];
    if (hecho != null || _pintando.contains(clave)) return hecho;
    _pintando.add(clave);
    dibujo.pintar(dpr).then((b) {
      _pintando.remove(clave);
      _hechos[clave] = b;
      alPintar();
    });
    return null;
  }
}

/// Un `GoogleMap` con los ajustes comunes de la app: el estilo estándar de
/// Google en la capa elegida con «Cambiar capa» ([CapaMapaPreferida]: «Mapa»
/// o «Híbrido»), zoom entre los límites de [AmbitoMapaCampo], sin rotar ni inclinar, sin
/// controles ni capas propias de Google (los controles son los de la app) y
/// sin «mi ubicación» de Google: la posición del dispositivo, si se pidió,
/// la dibuja cada mapa y nunca sale del dispositivo. Sin [interactivo] el
/// mapa no se mueve ni recibe gestos (vista previa dentro de una lista).
Widget mapaGoogleCampo({
  required PaletaCampo paleta,
  required gm.CameraPosition inicial,
  required bool interactivo,
  EdgeInsets relleno = EdgeInsets.zero,
  gm.MapCreatedCallback? alCrear,
  gm.CameraPositionCallback? alMoverCamara,
  VoidCallback? alDetenerCamara,
  gm.ArgumentCallback<gm.LatLng>? alTocar,
  Set<gm.Marker> marcadores = const {},
  Set<gm.Polygon> poligonos = const {},
  Set<gm.Polyline> lineas = const {},
}) {
  CapaMapaPreferida.cargar();
  return ColoredBox(
    color: ConfiguracionMapa.fondo(paleta),
    child: RellenoSistemaMapaCampo(
      builder: (context, sistema) => ValueListenableBuilder<CapaMapaCampo>(
        valueListenable: CapaMapaPreferida.actual,
        builder: (context, capa, _) => gm.GoogleMap(
          initialCameraPosition: inicial,
          mapType: capa.tipoGoogle,
          onMapCreated: alCrear,
          onCameraMove: alMoverCamara,
          onCameraIdle: alDetenerCamara,
          onTap: alTocar,
          // El logo y los avisos legales de Google, sobre la barra del
          // sistema si el mapa llega al borde de abajo.
          padding: relleno + sistema,
          minMaxZoomPreference: const gm.MinMaxZoomPreference(
            AmbitoMapaCampo.zoomMinimo,
            AmbitoMapaCampo.zoomMaximo,
          ),
          rotateGesturesEnabled: false,
          tiltGesturesEnabled: false,
          scrollGesturesEnabled: interactivo,
          zoomGesturesEnabled: interactivo,
          zoomControlsEnabled: false,
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          mapToolbarEnabled: false,
          compassEnabled: false,
          indoorViewEnabled: false,
          buildingsEnabled: false,
          trafficEnabled: false,
          // Interactivo, el mapa se queda con los gestos que empiezan sobre él
          // (como `flutter_map`); si no, pasan a la lista que lo contiene.
          gestureRecognizers: interactivo
              ? {
                  Factory<OneSequenceGestureRecognizer>(
                    EagerGestureRecognizer.new,
                  ),
                }
              : const {},
          markers: marcadores,
          polygons: poligonos,
          polylines: lineas,
        ),
      ),
    ),
  );
}

/// Cuánto del borde inferior de un mapa queda bajo la barra del sistema (los
/// tres botones de Android, la barra de gestos o el indicador de inicio de
/// iOS, `MediaQuery.viewPaddingOf(context).bottom`). Lo mide tras cada
/// layout: un mapa que no llega al borde de la pantalla (sobre una hoja, en
/// una tarjeta) recibe cero. Con eso el mapa corre su logo y sus avisos
/// legales hacia arriba.
class RellenoSistemaMapaCampo extends StatefulWidget {
  const RellenoSistemaMapaCampo({required this.builder, super.key});

  final Widget Function(BuildContext context, EdgeInsets sistema) builder;

  @override
  State<RellenoSistemaMapaCampo> createState() =>
      _RellenoSistemaMapaCampoState();
}

class _RellenoSistemaMapaCampoState extends State<RellenoSistemaMapaCampo> {
  double _tapado = 0;

  void _medir() {
    if (!mounted) return;
    final caja = context.findRenderObject();
    if (caja is! RenderBox || !caja.hasSize) return;
    final vista = MediaQuery.sizeOf(context);
    final barra = MediaQuery.viewPaddingOf(context).bottom;
    final abajo = caja.localToGlobal(Offset(0, caja.size.height)).dy;
    final tapado = (abajo - (vista.height - barra)).clamp(0.0, barra);
    if ((tapado - _tapado).abs() > 0.5) setState(() => _tapado = tapado);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _medir());
    return widget.builder(context, EdgeInsets.only(bottom: _tapado));
  }
}

/// Un mapa de Google conectado al `AmbitoMapaCampo` que lo contiene, como
/// [MotorMapaCampo]: los controles de zoom, el buscador de lugares y
/// «Usar mi ubicación» mueven este mapa. El estado lleva el controlador de
/// Google, el zoom actual y el tamaño del mapa para encuadrar.
mixin MotorGoogleCampo<T extends StatefulWidget> on State<T>
    implements MotorMapaCampo {
  gm.GoogleMapController? _mapa;
  MapaControladoCampo? _ambito;
  ValueChanged<double>? _avisoZoom;

  /// Zoom de la cámara; quien usa el mixin fija el inicial.
  double zoomGoogle = 12;

  /// Tamaño del mapa en el último layout (lo fija [conTamanoGoogle]).
  Size tamanoGoogle = Size.zero;

  /// El `padding` del `GoogleMap`, si lleva.
  EdgeInsets get rellenoCamaraGoogle => EdgeInsets.zero;

  /// El controlador de Google, cuando el mapa ya se creó.
  gm.GoogleMapController? get mapaGoogle => _mapa;

  @override
  set alCambiarZoom(ValueChanged<double>? aviso) {
    _avisoZoom = aviso;
    if (aviso != null && _mapa != null) aviso(zoomGoogle);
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
  void dispose() {
    _ambito?.desvincularMotor(this);
    super.dispose();
  }

  /// Para `onMapCreated`.
  void alCrearGoogle(gm.GoogleMapController mapa) {
    _mapa = mapa;
    _avisoZoom?.call(zoomGoogle);
  }

  /// Para `onCameraMove`.
  void alMoverCamaraGoogle(gm.CameraPosition posicion) {
    zoomGoogle = posicion.zoom;
    _avisoZoom?.call(zoomGoogle);
  }

  /// Envuelve el mapa para conocer su tamaño, que hace falta al encuadrar.
  Widget conTamanoGoogle(Widget Function() mapa) => LayoutBuilder(
    builder: (context, restricciones) {
      tamanoGoogle = restricciones.biggest;
      return mapa();
    },
  );

  Future<void> _mover(gm.CameraUpdate cambio, {required bool animado}) async {
    final mapa = _mapa;
    if (mapa == null) return;
    try {
      animado
          ? await mapa.animateCamera(cambio)
          : await mapa.moveCamera(cambio);
    } on Object {
      // El mapa todavía no está listo o ya se fue: la cámara queda donde
      // estaba.
    }
  }

  @override
  void moverA(GeoPunto centro, double zoom, {required bool animado}) => _mover(
    gm.CameraUpdate.newLatLngZoom(aLatLngGoogle(centro), zoom),
    animado: animado,
  );

  @override
  void zoomA(double zoom, {required bool animado}) =>
      _mover(gm.CameraUpdate.zoomTo(zoom), animado: animado);

  @override
  Future<void> encuadrar(
    List<GeoPunto> puntos, {
    required EdgeInsets relleno,
    required double zoomMaximo,
    bool animado = false,
  }) async {
    final camara = camaraParaEncuadrar(
      puntos: puntos,
      tamano: tamanoGoogle,
      relleno: relleno,
      zoomMaximo: zoomMaximo,
      rellenoCamara: rellenoCamaraGoogle,
    );
    if (camara == null) return;
    await _mover(
      gm.CameraUpdate.newLatLngZoom(camara.centro, camara.zoom),
      animado: animado,
    );
  }
}
