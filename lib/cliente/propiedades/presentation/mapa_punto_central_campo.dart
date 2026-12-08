import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/colores_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_mi_ubicacion_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/configuracion_mapa.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';

part 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo_google.dart';

/// Mapa para ubicar un lugar con un punto: la persona toca el mapa y ahí
/// queda el marcador naranja de marca (`ColoresCampo.naranjaMarca`); tocar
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
/// Android e iOS, en pruebas), con `flutter_map` como respaldo.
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

  @override
  State<MapaPuntoCentralCampo> createState() => _MapaPuntoCentralCampoState();
}

class _MapaPuntoCentralCampoState extends State<MapaPuntoCentralCampo> {
  /// El del `AmbitoMapaCampo` que lo contiene (sus controles de zoom y el
  /// buscador mueven este mapa) o, fuera de uno, uno propio.
  MapController? _propio;
  late MapController _controlador;

  /// El centro de la cámara, para «Marcar el centro del mapa».
  late GeoPunto _centro = widget.inicial;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controlador =
        AmbitoMapaCampo.de(context)?.controlador ??
        (_propio ??= MapController());
  }

  @override
  void dispose() {
    _propio?.dispose();
    super.dispose();
  }

  void _alMover(GeoPunto centro) {
    _centro = centro;
    widget.alMover?.call(centro);
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final l10n = AppLocalizations.of(context);
    final teselas = ConfiguracionMapa.teselas;
    final marcado = widget.marcado;
    final alMarcar = widget.alMarcar;
    return Semantics(
      container: true,
      label: widget.etiqueta,
      customSemanticsActions: {
        if (alMarcar != null)
          CustomSemanticsAction(label: l10n.mapaMarcarCentro): () =>
              alMarcar(_centro),
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ConfiguracionMapa.usaGoogle())
            ClipRect(
              child: _MapaPuntoCentralGoogle(
                inicial: widget.inicial,
                zoomInicial: widget.zoomInicial,
                alMover: _alMover,
                marcado: marcado,
                alMarcar: alMarcar,
              ),
            )
          else
            ClipRect(
              child: FlutterMap(
                mapController: _controlador,
                options: MapOptions(
                  backgroundColor: ConfiguracionMapa.fondo(paleta),
                  minZoom: AmbitoMapaCampo.zoomMinimo,
                  maxZoom: AmbitoMapaCampo.zoomMaximo,
                  initialCenter: LatLng(
                    widget.inicial.latitud,
                    widget.inicial.longitud,
                  ),
                  initialZoom: widget.zoomInicial,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onTap: alMarcar == null
                      ? null
                      : (_, p) => alMarcar(GeoPunto(p.latitude, p.longitude)),
                  onPositionChanged: (camara, _) => _alMover(
                    GeoPunto(camara.center.latitude, camara.center.longitude),
                  ),
                ),
                children: [
                  if (teselas)
                    TileLayer(
                      urlTemplate: ConfiguracionMapa.urlTeselas,
                      userAgentPackageName: ConfiguracionMapa.agenteUsuario,
                    ),
                  const CapaMiUbicacionCampo(),
                  if (marcado != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(marcado.latitud, marcado.longitud),
                          width: MapaPuntoCentralCampo.altoPin,
                          height: MapaPuntoCentralCampo.altoPin,
                          alignment: Alignment.topCenter,
                          child: Icon(
                            Icons.location_on_rounded,
                            key: const ValueKey('mapa-punto-central-pin'),
                            size: MapaPuntoCentralCampo.altoPin,
                            color: ColoresCampo.naranjaMarca,
                            shadows: [
                              Shadow(
                                color: paleta.texto.withValues(alpha: 0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  if (teselas)
                    MediaQuery.withNoTextScaling(
                      child: SimpleAttributionWidget(
                        source: Text(l10n.uiOpenstreetmap),
                        backgroundColor: paleta.superficie,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
