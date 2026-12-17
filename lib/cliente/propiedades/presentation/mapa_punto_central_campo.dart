import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import 'package:agroya/nucleo/ui/colores_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/configuracion_mapa.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_no_disponible_campo.dart';

part 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo_google.dart';

/// Mapa para ubicar un lugar con un solo punto: el pin ámbar fijo al centro.
/// La persona mueve el mapa debajo hasta dejar la punta del pin sobre el
/// lugar; el punto elegido es siempre el centro de la cámara, que [alMover]
/// informa en cada movimiento (el buscador, el zoom y «Usar mi ubicación»
/// también lo mueven). Tocar el mapa lo centra en el punto tocado, sin poner
/// otro marcador. Con el lector de pantalla se mueve con el buscador y
/// «Usar mi ubicación».
///
/// Con [alMover] nulo el mapa solo muestra [marcado] con el marcador ámbar
/// de acento (`paleta.ambar`, con contorno de superficie, más chico que el
/// pin central): es la miniatura de un punto ya elegido.
///
/// Se dibuja sobre Google Maps; sin Google Maps (sin clave, fuera de
/// Android e iOS, en pruebas) muestra la tarjeta «Mapa no disponible».
///
/// No pide la ubicación del dispositivo ni guarda posiciones: abre en
/// [inicial] y solo informa dónde quedó el centro. Si en su
/// `AmbitoMapaCampo` se tocó «Usar mi ubicación», dibuja el punto «estás
/// aquí» y centra el mapa ahí.
class MapaPuntoCentralCampo extends StatelessWidget {
  const MapaPuntoCentralCampo({
    required this.inicial,
    required this.etiqueta,
    this.alMover,
    this.marcado,
    this.zoomInicial = 12,
    super.key,
  });

  /// Dónde abre el mapa.
  final GeoPunto inicial;

  /// El centro de la cámara (el punto bajo el pin) tras cada movimiento;
  /// con él el mapa es interactivo y muestra el pin central.
  final ValueChanged<GeoPunto>? alMover;

  /// El punto ya elegido que muestra la miniatura (sin [alMover]); `null`
  /// si no hay.
  final GeoPunto? marcado;

  /// Descripción del mapa para el lector de pantalla.
  final String etiqueta;
  final double zoomInicial;

  /// Alto del pin central.
  static const double altoPin = 44;

  /// Lado del marcador de la miniatura: más chico que el pin central.
  static const double altoMarcado = 36;

  @override
  Widget build(BuildContext context) {
    final alMover = this.alMover;
    if (!ConfiguracionMapa.usaGoogle()) {
      // Sin Google Maps no hay mapa que mover ni pin.
      return const MapaNoDisponibleCampo();
    }
    return Semantics(
      container: true,
      label: etiqueta,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            _MapaPuntoCentralGoogle(
              inicial: inicial,
              zoomInicial: zoomInicial,
              alMover: alMover,
              // Un solo punto: con el pin central no se dibuja otro marcador.
              marcado: alMover == null ? marcado : null,
            ),
            if (alMover != null) const PinCentralMapaCampo(),
          ],
        ),
      ),
    );
  }
}

/// El pin fijo al centro del mapa: el mapa se mueve debajo y la punta queda
/// sobre el centro exacto, el punto que se elige. La gota ámbar
/// (`paleta.ambar`) lleva un contorno blanco de [PinCentralMapaCampo.borde]
/// y una sombra sutil para resaltar sobre el satélite. Público solo para
/// probarlo sin Google Maps.
@visibleForTesting
class PinCentralMapaCampo extends StatelessWidget {
  const PinCentralMapaCampo({super.key});

  /// Ancho del contorno blanco por fuera de la gota.
  static const double borde = 2.5;

  @override
  Widget build(BuildContext context) {
    const icono = Icons.location_on_rounded;
    final glifo = String.fromCharCode(icono.codePoint);
    const estilo = TextStyle(
      fontFamily: 'MaterialIcons',
      fontSize: MapaPuntoCentralCampo.altoPin,
      height: 1,
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Center(
          child: Transform.translate(
            offset: const Offset(0, -MapaPuntoCentralCampo.altoPin / 2),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // El contorno: el mismo glifo con trazo blanco (la mitad del
                // trazo cae por fuera de la gota) y la sombra que lo hace
                // «flotar» sobre el mapa.
                Text(
                  glifo,
                  key: const ValueKey('mapa-punto-central-borde'),
                  textScaler: TextScaler.noScaling,
                  style: estilo.copyWith(
                    fontFamily: icono.fontFamily,
                    package: icono.fontPackage,
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = borde * 2
                      ..strokeJoin = StrokeJoin.round
                      ..color = ColoresCampo.textoPrincipal,
                    shadows: [
                      Shadow(
                        color: context.paleta.texto.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                ),
                Icon(
                  icono,
                  key: const ValueKey('mapa-punto-central-pin'),
                  size: MapaPuntoCentralCampo.altoPin,
                  color: context.paleta.ambar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
