import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/paleta_campo.dart';
import '../dominio/dominio.dart';
import 'ambito_mapa_campo.dart';
import 'boton_mi_ubicacion_campo.dart';
import 'configuracion_mapa.dart';
import 'mapa_google_campo.dart';

part 'mapa_punto_central_campo_google.dart';

/// Mapa para ubicar un lugar con un punto: el pin queda fijo en el centro y
/// la persona mueve el mapa debajo hasta dejarlo donde quiere (la entrada
/// del campo). Cada movimiento informa el centro nuevo por [alMover]; el pin
/// no se arrastra, así el gesto es el mismo que para mirar el mapa.
///
/// Se dibuja sobre Google Maps; sin Google Maps (sin clave, fuera de
/// Android e iOS, en pruebas), con `flutter_map` como respaldo.
///
/// No pide la ubicación del dispositivo ni guarda posiciones: abre en
/// [inicial] y solo informa lo que la persona eligió. Si en su
/// `AmbitoMapaCampo` se tocó «Usar mi ubicación», dibuja el punto «estás
/// aquí» y el centrado mueve el pin hasta ahí; el punto queda marcado solo
/// cuando la persona lo confirma en su pantalla.
class MapaPuntoCentralCampo extends StatefulWidget {
  const MapaPuntoCentralCampo({
    required this.inicial,
    required this.alMover,
    required this.etiqueta,
    this.zoomInicial = 12,
    super.key,
  });

  final GeoPunto inicial;
  final ValueChanged<GeoPunto> alMover;

  /// Descripción del mapa para el lector de pantalla.
  final String etiqueta;
  final double zoomInicial;

  /// Alto del pin central.
  static const double altoPin = 44;

  @override
  State<MapaPuntoCentralCampo> createState() => _MapaPuntoCentralCampoState();
}

class _MapaPuntoCentralCampoState extends State<MapaPuntoCentralCampo> {
  /// El del `AmbitoMapaCampo` que lo contiene (sus controles de zoom y el
  /// buscador mueven este mapa) o, fuera de uno, uno propio.
  MapController? _propio;
  late MapController _controlador;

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

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final l10n = AppLocalizations.of(context);
    final teselas = ConfiguracionMapa.teselas;
    return Semantics(
      container: true,
      label: widget.etiqueta,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ConfiguracionMapa.usaGoogle())
            ClipRect(
              child: _MapaPuntoCentralGoogle(
                inicial: widget.inicial,
                zoomInicial: widget.zoomInicial,
                alMover: widget.alMover,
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
                  onPositionChanged: (camara, _) => widget.alMover(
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
          // La punta del pin queda sobre el centro del mapa.
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -MapaPuntoCentralCampo.altoPin / 2),
                child: Icon(
                  Icons.location_on_rounded,
                  key: const ValueKey('mapa-punto-central-pin'),
                  size: MapaPuntoCentralCampo.altoPin,
                  color: paleta.cabecera,
                  shadows: [
                    Shadow(
                      color: paleta.texto.withValues(alpha: 0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
