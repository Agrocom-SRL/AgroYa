import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/tokens_campo.dart';
import '../dominio/geo.dart';
import 'mapa_expandible_campo.dart';

/// Lo que un control sobre el mapa puede hacer con él: acercar, alejar,
/// llevarlo a un punto y saber en qué zoom está.
abstract interface class MapaControladoCampo {
  /// El controlador del `FlutterMap` del ámbito.
  MapController get controlador;

  /// Zoom actual; nulo hasta que el mapa informa su primera cámara.
  ValueListenable<double?> get zoom;

  /// Dónde está el dispositivo, si la persona lo pidió con «Usar mi
  /// ubicación» (`BotonMiUbicacionCampo`); los mapas del ámbito la dibujan
  /// como un punto. Vive solo en memoria mientras el mapa está abierto: no
  /// se guarda ni se envía.
  ValueListenable<GeoPunto?> get miUbicacion;

  /// Fija [miUbicacion] (para que el mapa la dibuje).
  void mostrarMiUbicacion(GeoPunto punto);

  /// Un nivel más cerca, sin pasar de [AmbitoMapaCampo.zoomMaximo].
  void acercar();

  /// Un nivel más lejos, sin bajar de [AmbitoMapaCampo.zoomMinimo].
  void alejar();

  /// Centra el mapa en [punto] con [zoom] (un salto: el destino puede estar
  /// a cientos de kilómetros).
  void irA(GeoPunto punto, double zoom);

  /// Deja a la vista todos los [puntos] dentro de [relleno], sin acercar
  /// más de [zoomMaximo] (recentrar un mapa a pantalla completa).
  void encuadrar(
    List<GeoPunto> puntos, {
    EdgeInsets relleno = const EdgeInsets.all(40),
    double zoomMaximo = 16.5,
  });

  /// Conecta un mapa que no es `FlutterMap` (Google Maps): mientras está
  /// conectado, acercar, alejar e [irA] lo mueven a él y no a [controlador].
  void vincularMotor(MotorMapaCampo motor);

  /// Desconecta [motor] si es el conectado.
  void desvincularMotor(MotorMapaCampo motor);
}

/// Un mapa ajeno a `flutter_map` que el ámbito puede mover. Informa su zoom
/// con [MapaControladoCampo.zoom] a través de [alCambiarZoom].
abstract interface class MotorMapaCampo {
  /// Lleva la cámara a [centro] con [zoom]; con [animado] en falso, de golpe.
  void moverA(GeoPunto centro, double zoom, {required bool animado});

  /// Cambia el zoom sin mover el centro.
  void zoomA(double zoom, {required bool animado});

  /// Deja a la vista todos los [puntos] dentro de [relleno], sin acercar
  /// más de [zoomMaximo].
  Future<void> encuadrar(
    List<GeoPunto> puntos, {
    required EdgeInsets relleno,
    required double zoomMaximo,
    bool animado = false,
  });

  /// Lo llama el ámbito al conectarlo: el motor avisa así cada zoom nuevo.
  set alCambiarZoom(ValueChanged<double>? aviso);
}

/// Ámbito de un mapa con controles: crea el `MapController` que comparten
/// el mapa de adentro (`MapaPuntosCampo`, `MapaPuntoCentralCampo`,
/// `MapaLote`, que lo toman si no traen uno propio) y los controles que van
/// encima ([ControlesZoomMapaCampo], el buscador de lugares). Un mapa de
/// Google Maps se conecta con [MapaControladoCampo.vincularMotor].
///
/// El cambio de zoom con los botones dura [MovimientoCampo.rapida]; con
/// «reducir movimiento» es un salto. No guarda posiciones: solo mueve la
/// cámara que la persona ve.
class AmbitoMapaCampo extends StatefulWidget {
  const AmbitoMapaCampo({required this.child, super.key});

  final Widget child;

  /// Todo Bolivia a la vista en un teléfono.
  static const double zoomMinimo = 5;

  /// Lo más cerca que se acerca un mapa: más allá, el lote ya no gana
  /// detalle.
  static const double zoomMaximo = 18;

  /// El ámbito más cercano, o nulo si el mapa no está dentro de uno.
  static MapaControladoCampo? de(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_AmbitoHeredado>()?.estado;

  @override
  State<AmbitoMapaCampo> createState() => _AmbitoMapaCampoState();
}

class _AmbitoMapaCampoState extends State<AmbitoMapaCampo>
    with SingleTickerProviderStateMixin
    implements MapaControladoCampo {
  @override
  final MapController controlador = MapController();

  @override
  final ValueNotifier<double?> zoom = ValueNotifier(null);

  @override
  final ValueNotifier<GeoPunto?> miUbicacion = ValueNotifier(null);

  @override
  void mostrarMiUbicacion(GeoPunto punto) => miUbicacion.value = punto;

  late final AnimationController _animacion = AnimationController(
    vsync: this,
    duration: MovimientoCampo.rapida,
  );
  late final StreamSubscription<MapEvent> _eventos;
  Animation<double>? _zoomAnimado;
  LatLng? _centroAnimado;
  MotorMapaCampo? _motor;

  @override
  void vincularMotor(MotorMapaCampo motor) {
    _motor = motor;
    motor.alCambiarZoom = (z) => zoom.value = z;
  }

  @override
  void desvincularMotor(MotorMapaCampo motor) {
    if (!identical(_motor, motor)) return;
    motor.alCambiarZoom = null;
    _motor = null;
  }

  @override
  void initState() {
    super.initState();
    _eventos = controlador.mapEventStream.listen(
      (e) => zoom.value = e.camera.zoom,
    );
    _animacion.addListener(_alAnimar);
  }

  @override
  void dispose() {
    _eventos.cancel();
    _animacion.dispose();
    zoom.dispose();
    miUbicacion.dispose();
    controlador.dispose();
    super.dispose();
  }

  /// La cámara actual, o nula si el mapa todavía no se montó.
  MapCamera? get _camara {
    try {
      return controlador.camera;
    } on Object {
      return null;
    }
  }

  void _alAnimar() {
    final z = _zoomAnimado;
    final c = _centroAnimado;
    if (z == null || c == null) return;
    controlador.move(c, z.value);
  }

  void _cambiarZoom(double paso) {
    final motor = _motor;
    if (motor != null) {
      final desde = zoom.value;
      if (desde == null) return;
      final hasta = (desde + paso).roundToDouble().clamp(
        AmbitoMapaCampo.zoomMinimo,
        AmbitoMapaCampo.zoomMaximo,
      );
      if (hasta != desde) {
        motor.zoomA(hasta, animado: !MovimientoCampo.reducido(context));
      }
      return;
    }
    final camara = _camara;
    if (camara == null) return;
    final desde = _zoomAnimado?.value ?? camara.zoom;
    // A niveles enteros: el siguiente nivel, no «nivel actual más uno».
    final hasta = (desde + paso).roundToDouble().clamp(
      AmbitoMapaCampo.zoomMinimo,
      AmbitoMapaCampo.zoomMaximo,
    );
    if (hasta == desde) return;
    if (MovimientoCampo.reducido(context)) {
      _animacion.stop();
      _zoomAnimado = null;
      controlador.move(camara.center, hasta);
      return;
    }
    _centroAnimado = camara.center;
    _zoomAnimado = Tween<double>(begin: desde, end: hasta).animate(
      CurvedAnimation(parent: _animacion, curve: MovimientoCampo.entrada),
    );
    _animacion.forward(from: 0).whenCompleteOrCancel(() => _zoomAnimado = null);
  }

  @override
  void acercar() => _cambiarZoom(1);

  @override
  void alejar() => _cambiarZoom(-1);

  @override
  void irA(GeoPunto punto, double zoom) {
    final limitado = zoom.clamp(
      AmbitoMapaCampo.zoomMinimo,
      AmbitoMapaCampo.zoomMaximo,
    );
    if (_motor case final motor?) {
      motor.moverA(punto, limitado, animado: false);
      return;
    }
    if (_camara == null) return;
    _animacion.stop();
    _zoomAnimado = null;
    controlador.move(LatLng(punto.latitud, punto.longitud), limitado);
  }

  @override
  void encuadrar(
    List<GeoPunto> puntos, {
    EdgeInsets relleno = const EdgeInsets.all(40),
    double zoomMaximo = 16.5,
  }) {
    if (puntos.isEmpty) return;
    if (_motor case final motor?) {
      motor.encuadrar(puntos, relleno: relleno, zoomMaximo: zoomMaximo);
      return;
    }
    if (_camara == null) return;
    _animacion.stop();
    _zoomAnimado = null;
    controlador.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final p in puntos) LatLng(p.latitud, p.longitud)],
        padding: relleno,
        maxZoom: zoomMaximo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      _AmbitoHeredado(estado: this, child: widget.child);
}

class _AmbitoHeredado extends InheritedWidget {
  const _AmbitoHeredado({required this.estado, required super.child});

  final _AmbitoMapaCampoState estado;

  @override
  bool updateShouldNotify(_AmbitoHeredado anterior) => false;
}

/// Botones «Acercar el mapa» (+) y «Alejar el mapa» (−) de 48, con la forma
/// de [ControlMapaCampo], para el mapa del [AmbitoMapaCampo] más cercano.
/// En el zoom máximo o mínimo el botón correspondiente se apaga. En
/// [direccion] horizontal van − y + de izquierda a derecha; en vertical, +
/// arriba y − abajo. Fuera de un ámbito no pinta nada.
class ControlesZoomMapaCampo extends StatelessWidget {
  const ControlesZoomMapaCampo({
    this.direccion = Axis.vertical,
    this.lado = ObjetivoTactilCampo.minimo,
    this.sombra = false,
    super.key,
  });

  final Axis direccion;

  /// Con la sombra suave de `ControlMapaCampo.sombra` (sobre un mapa a sangre).
  final bool sombra;

  /// Lado de cada botón (`ControlMapaCampo.lado`).
  final double lado;

  @override
  Widget build(BuildContext context) {
    final ambito = AmbitoMapaCampo.de(context);
    if (ambito == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<double?>(
      valueListenable: ambito.zoom,
      builder: (context, zoom, _) {
        final acercar = ControlMapaCampo(
          key: const ValueKey('mapa-acercar'),
          icono: Icons.add_rounded,
          tooltip: l10n.mapaExpandibleAcercar,
          lado: lado,
          sombra: sombra,
          onPressed: zoom != null && zoom >= AmbitoMapaCampo.zoomMaximo
              ? null
              : ambito.acercar,
        );
        final alejar = ControlMapaCampo(
          key: const ValueKey('mapa-alejar'),
          icono: Icons.remove_rounded,
          tooltip: l10n.mapaExpandibleAlejar,
          lado: lado,
          sombra: sombra,
          onPressed: zoom != null && zoom <= AmbitoMapaCampo.zoomMinimo
              ? null
              : ambito.alejar,
        );
        const separacion = SizedBox.square(dimension: EspaciadoCampo.s);
        return Flex(
          direction: direccion,
          mainAxisSize: MainAxisSize.min,
          children: direccion == Axis.vertical
              ? [acercar, separacion, alejar]
              : [alejar, separacion, acercar],
        );
      },
    );
  }
}
