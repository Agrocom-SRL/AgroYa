import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/configuracion_mapa.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_no_disponible_campo.dart';

part 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo_google.dart';

/// Mapa para ubicar un lugar con un punto: la persona toca el mapa y ahí
/// queda el marcador ámbar de acento (`paleta.ambar`, con contorno de
/// superficie, más chico que el pin central que flota); tocar
/// otro lugar lo mueve. Cada toque informa el punto por [alMarcar] y el
/// marcador se dibuja en [marcado] (sin él, no hay marcador); con [alMarcar]
/// nulo el mapa solo muestra el punto (miniatura).
///
/// Con el lector de pantalla, que no puede tocar un lugar exacto, el mapa
/// ofrece la acción «Marcar el centro del mapa»: la persona mueve el mapa
/// hasta dejar el centro donde quiere y lo marca. [alMover] informa el
/// centro de la cámara en cada movimiento (el buscador y el zoom lo mueven).
///
/// Se dibuja sobre Google Maps; sin Google Maps (sin clave, fuera de
/// Android e iOS, en pruebas) muestra la tarjeta «Mapa no disponible».
///
/// No pide la ubicación del dispositivo ni guarda posiciones: abre en
/// [inicial] y solo informa lo que la persona eligió. Si en su
/// `AmbitoMapaCampo` se tocó «Usar mi ubicación», dibuja el punto «estás
/// aquí» y centra el mapa ahí, pero nunca marca el punto por ella: lo marca
/// la persona al tocar.
class MapaPuntoCentralCampo extends StatefulWidget {
  const MapaPuntoCentralCampo({
    required this.inicial,
    required this.etiqueta,
    this.alMover,
    this.marcado,
    this.alMarcar,
    this.zoomInicial = 12,
    super.key,
  });

  /// Dónde abre el mapa.
  final GeoPunto inicial;

  /// El centro de la cámara tras cada movimiento.
  final ValueChanged<GeoPunto>? alMover;

  /// El punto elegido, donde va el marcador; `null` si aún no hay.
  final GeoPunto? marcado;

  /// La persona marcó un punto: tocó el mapa o marcó su centro.
  final ValueChanged<GeoPunto>? alMarcar;

  /// Descripción del mapa para el lector de pantalla.
  final String etiqueta;
  final double zoomInicial;

  /// Alto del marcador.
  static const double altoPin = 44;

  /// Lado del marcador ya asentado: más chico que el pin central.
  static const double altoMarcado = 36;

  @override
  State<MapaPuntoCentralCampo> createState() => _MapaPuntoCentralCampoState();
}

class _MapaPuntoCentralCampoState extends State<MapaPuntoCentralCampo> {
  /// El centro de la cámara, para «Marcar el centro del mapa».
  late GeoPunto _centro = widget.inicial;

  void _alMover(GeoPunto centro) {
    _centro = centro;
    widget.alMover?.call(centro);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final alMarcar = widget.alMarcar;
    if (!ConfiguracionMapa.usaGoogle()) {
      // Sin Google Maps no hay mapa que mover: ni mira ni «Marcar aquí».
      return const MapaNoDisponibleCampo();
    }
    return Semantics(
      container: true,
      label: widget.etiqueta,
      customSemanticsActions: {
        if (alMarcar != null)
          CustomSemanticsAction(label: l10n.mapaMarcarCentro): () =>
              alMarcar(_centro),
      },
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            _MapaPuntoCentralGoogle(
              inicial: widget.inicial,
              zoomInicial: widget.zoomInicial,
              alMover: _alMover,
              marcado: widget.marcado,
              alMarcar: alMarcar,
            ),
            if (alMarcar != null)
              ControlMarcarCentroCampo(alMarcar: () => alMarcar(_centro)),
          ],
        ),
      ),
    );
  }
}

/// Los controles sobre el mapa: la mira fija al centro (el mapa se mueve
/// debajo y la punta del pin queda sobre el punto que se marcará) y el botón
/// «Marcar aquí». Público solo para probarlo sin Google Maps.
@visibleForTesting
class ControlMarcarCentroCampo extends StatelessWidget {
  const ControlMarcarCentroCampo({required this.alMarcar, super.key});

  final VoidCallback alMarcar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        const _MiraDelCentro(),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
            child: BotonSecundarioCampo(
              key: const ValueKey('mapa-marcar-aqui'),
              texto: l10n.mapaMarcarAqui,
              icono: Icons.add_location_alt_outlined,
              onPressed: alMarcar,
            ),
          ),
        ),
      ],
    );
  }
}

/// El pin fijo al centro del mapa; la punta queda sobre el centro exacto.
class _MiraDelCentro extends StatelessWidget {
  const _MiraDelCentro();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Center(
          child: Transform.translate(
            offset: const Offset(0, -MapaPuntoCentralCampo.altoPin / 2),
            child: Icon(
              Icons.location_on_rounded,
              size: MapaPuntoCentralCampo.altoPin,
              color: context.paleta.ambar,
              // Contorno de superficie y sombra alta: «flota» sobre el mapa.
              shadows: [
                Shadow(color: context.paleta.superficie, blurRadius: 2),
                Shadow(
                  color: context.paleta.texto.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
