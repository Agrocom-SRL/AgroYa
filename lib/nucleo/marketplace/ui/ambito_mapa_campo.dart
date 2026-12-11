import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/tokens_campo.dart';
import '../dominio/geo.dart';
import 'mapa_expandible_campo.dart';

/// Lo que un control sobre el mapa puede hacer con él: acercar, alejar,
/// llevarlo a un punto y saber en qué zoom está.
abstract interface class MapaControladoCampo {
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

  /// Conecta un mapa de Google Maps: mientras está conectado, acercar,
  /// alejar, [irA] y [encuadrar] lo mueven a él. Sin mapa conectado (la
  /// tarjeta «Mapa no disponible») no hacen nada.
  void vincularMotor(MotorMapaCampo motor);

  /// Desconecta [motor] si es el conectado.
  void desvincularMotor(MotorMapaCampo motor);
}

/// Un mapa de Google Maps que el ámbito puede mover. Informa su zoom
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

/// Ámbito de un mapa con controles: reúne el mapa de adentro (`MapaLote`,
/// `MapaPuntosCampo`, `MapaPuntoCentralCampo`, `MapaSolicitudes`), que se
/// conecta con [MapaControladoCampo.vincularMotor], y los controles que van
/// encima ([ControlesZoomMapaCampo], el buscador de lugares).
///
/// El cambio de zoom con los botones es un solo paso entero; la animación la
/// hace Google Maps y con «reducir movimiento» es un salto. No guarda
/// posiciones: solo mueve la cámara que la persona ve.
class AmbitoMapaCampo extends StatefulWidget {
  const AmbitoMapaCampo({required this.child, super.key});

  final Widget child;

  /// Todo Bolivia a la vista en un teléfono.
  static const double zoomMinimo = 5;

  /// Lo más cerca que se acerca un mapa: más allá, el terreno ya no gana
  /// detalle.
  static const double zoomMaximo = 18;

  /// El ámbito más cercano, o nulo si el mapa no está dentro de uno.
  static MapaControladoCampo? de(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_AmbitoHeredado>()?.estado;

  @override
  State<AmbitoMapaCampo> createState() => _AmbitoMapaCampoState();
}

class _AmbitoMapaCampoState extends State<AmbitoMapaCampo>
    implements MapaControladoCampo {
  @override
  final ValueNotifier<double?> zoom = ValueNotifier(null);

  @override
  final ValueNotifier<GeoPunto?> miUbicacion = ValueNotifier(null);

  @override
  void mostrarMiUbicacion(GeoPunto punto) => miUbicacion.value = punto;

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
  void dispose() {
    zoom.dispose();
    miUbicacion.dispose();
    super.dispose();
  }

  void _cambiarZoom(double paso) {
    final motor = _motor;
    final desde = zoom.value;
    if (motor == null || desde == null) return;
    // A niveles enteros: el siguiente nivel, no «nivel actual más uno».
    final hasta = (desde + paso).roundToDouble().clamp(
      AmbitoMapaCampo.zoomMinimo,
      AmbitoMapaCampo.zoomMaximo,
    );
    if (hasta != desde) {
      motor.zoomA(hasta, animado: !MovimientoCampo.reducido(context));
    }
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
    _motor?.moverA(punto, limitado, animado: false);
  }

  @override
  void encuadrar(
    List<GeoPunto> puntos, {
    EdgeInsets relleno = const EdgeInsets.all(40),
    double zoomMaximo = 16.5,
  }) {
    if (puntos.isEmpty) return;
    _motor?.encuadrar(puntos, relleno: relleno, zoomMaximo: zoomMaximo);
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
