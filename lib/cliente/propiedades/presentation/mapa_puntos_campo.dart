import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_mi_ubicacion_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/configuracion_mapa.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';

part 'package:agroya/cliente/propiedades/presentation/mapa_puntos_campo_google.dart';

LatLng _ll(GeoPunto p) => LatLng(p.latitud, p.longitud);

/// Un pin de [MapaPuntosCampo]: un lugar con nombre (una propiedad es un
/// punto, no un contorno).
class PuntoMapaCampo {
  const PuntoMapaCampo({
    required this.id,
    required this.punto,
    required this.etiqueta,
  });

  final String id;
  final GeoPunto punto;

  /// Nombre que anuncia el lector de pantalla al llegar al pin.
  final String etiqueta;
}

/// Mapa con un pin por lugar, encuadrado para que se vean todos. Sobre
/// Google Maps como `MapaLote`; sin Google Maps, con `flutter_map` como
/// respaldo (sin teselas en pruebas y sin red: queda el fondo con los
/// pines). Sobre Google Maps los pines no se anuncian uno por uno: la lista
/// que acompaña al mapa (la hoja de `MapaConHojaCampo`) dice lo mismo y
/// elige lo mismo.
///
/// Con [alTocar] cada pin es un botón de 48; el [seleccionado] va más grande
/// en el acento y la cámara lo centra cuando cambia. Con [interactivo] en
/// falso el mapa no se mueve (vista previa dentro de una lista). No guarda
/// ninguna posición: pinta lo que recibe.
class MapaPuntosCampo extends StatefulWidget {
  const MapaPuntosCampo({
    required this.puntos,
    required this.etiqueta,
    this.seleccionado,
    this.alTocar,
    this.interactivo = true,
    this.relleno = rellenoPorDefecto,
    super.key,
  });

  final List<PuntoMapaCampo> puntos;

  /// Descripción del mapa para el lector de pantalla.
  final String etiqueta;

  /// Id del punto resaltado.
  final String? seleccionado;
  final ValueChanged<PuntoMapaCampo>? alTocar;
  final bool interactivo;

  /// Margen del encuadre inicial: los pines quedan dentro. Un mapa a sangre
  /// lo agranda arriba para que no queden bajo la barra de estado ni bajo
  /// los controles flotantes.
  final EdgeInsets relleno;

  /// Encuadre de un mapa en un bloque (sin controles encima).
  static const EdgeInsets rellenoPorDefecto = EdgeInsets.fromLTRB(
    36,
    56,
    36,
    28,
  );

  /// Centro del área agrícola de Santa Cruz, para un mapa sin puntos.
  static const GeoPunto centroPorDefecto = GeoPunto(-17.2, -62.65);

  @override
  State<MapaPuntosCampo> createState() => _MapaPuntosCampoState();
}

class _MapaPuntosCampoState extends State<MapaPuntosCampo> {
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

  bool _listo = false;

  /// Los puntos llegaron (antes no había ninguno) cuando el mapa todavía no
  /// estaba listo: se encuadran al estarlo.
  bool _encuadrePendiente = false;

  static const _zoomMaximo = 13.0;

  @override
  void didUpdateWidget(MapaPuntosCampo anterior) {
    super.didUpdateWidget(anterior);
    // Un mapa que se pinta antes de tener puntos (mientras cargan) se
    // encuadra cuando llegan, como si hubiera nacido con ellos.
    if (anterior.puntos.isEmpty && widget.puntos.isNotEmpty) {
      if (_listo) {
        _encuadrar();
      } else {
        _encuadrePendiente = true;
      }
      return;
    }
    final elegido = _elegido;
    if (_listo &&
        elegido != null &&
        widget.seleccionado != anterior.seleccionado) {
      _controlador.move(_ll(elegido.punto), _controlador.camera.zoom);
    }
  }

  void _alEstarListo() {
    _listo = true;
    if (_encuadrePendiente) {
      _encuadrePendiente = false;
      _encuadrar();
    }
  }

  /// Centra el elegido o, si no hay, encuadra todos los puntos.
  void _encuadrar() {
    final puntos = widget.puntos;
    final elegido = _elegido;
    if (elegido != null || puntos.length == 1) {
      _controlador.move(_ll((elegido ?? puntos.first).punto), _zoomMaximo);
      return;
    }
    _controlador.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final p in puntos) _ll(p.punto)],
        padding: widget.relleno,
        maxZoom: _zoomMaximo,
      ),
    );
  }

  @override
  void dispose() {
    _propio?.dispose();
    super.dispose();
  }

  PuntoMapaCampo? get _elegido {
    for (final p in widget.puntos) {
      if (p.id == widget.seleccionado) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final l10n = AppLocalizations.of(context);
    final teselas = ConfiguracionMapa.teselas;
    final puntos = widget.puntos;
    final elegido = _elegido;
    final varios = puntos.length > 1;
    final centro =
        elegido?.punto ??
        (puntos.isEmpty
            ? MapaPuntosCampo.centroPorDefecto
            : puntos.first.punto);
    if (ConfiguracionMapa.usaGoogle()) {
      return Semantics(
        container: true,
        label: widget.etiqueta,
        child: ClipRect(
          child: _MapaPuntosGoogle(
            puntos: puntos,
            seleccionado: widget.seleccionado,
            alTocar: widget.alTocar,
            interactivo: widget.interactivo,
            relleno: widget.relleno,
          ),
        ),
      );
    }
    return Semantics(
      container: true,
      label: widget.etiqueta,
      child: ClipRect(
        child: FlutterMap(
          mapController: _controlador,
          options: MapOptions(
            backgroundColor: ConfiguracionMapa.fondo(paleta),
            minZoom: AmbitoMapaCampo.zoomMinimo,
            maxZoom: AmbitoMapaCampo.zoomMaximo,
            initialCenter: _ll(centro),
            initialZoom: puntos.isEmpty ? 9 : _zoomMaximo,
            initialCameraFit: varios && elegido == null
                ? CameraFit.coordinates(
                    coordinates: [for (final p in puntos) _ll(p.punto)],
                    padding: widget.relleno,
                    maxZoom: _zoomMaximo,
                  )
                : null,
            onMapReady: _alEstarListo,
            interactionOptions: InteractionOptions(
              flags: widget.interactivo
                  ? InteractiveFlag.all &
                        ~InteractiveFlag.rotate &
                        ~InteractiveFlag.doubleTapZoom
                  : InteractiveFlag.none,
            ),
          ),
          children: [
            if (teselas)
              TileLayer(
                urlTemplate: ConfiguracionMapa.urlTeselas,
                userAgentPackageName: ConfiguracionMapa.agenteUsuario,
              ),
            const CapaMiUbicacionCampo(),
            MarkerLayer(
              markers: [
                for (final p in puntos)
                  Marker(
                    key: ValueKey('pin-${p.id}'),
                    point: _ll(p.punto),
                    width: ObjetivoTactilCampo.minimo,
                    height: ObjetivoTactilCampo.minimo,
                    alignment: Alignment.topCenter,
                    child: _Pin(
                      etiqueta: p.etiqueta,
                      activo: p.id == widget.seleccionado,
                      alTocar: widget.alTocar == null
                          ? null
                          : () {
                              HapticaCampo.seleccion();
                              widget.alTocar!(p);
                            },
                    ),
                  ),
              ],
            ),
            if (teselas)
              // La atribución legal no escala con el texto del sistema.
              MediaQuery.withNoTextScaling(
                child: SimpleAttributionWidget(
                  source: Text(l10n.uiOpenstreetmap),
                  backgroundColor: paleta.superficie,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pin de un lugar: la punta queda sobre el punto. El elegido, más grande y
/// en el acento; el resto, en el color de cabecera.
class _Pin extends StatelessWidget {
  const _Pin({required this.etiqueta, required this.activo, this.alTocar});

  final String etiqueta;
  final bool activo;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Semantics(
      label: etiqueta,
      button: alTocar != null,
      selected: activo,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alTocar,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Icon(
            Icons.location_on_rounded,
            size: activo ? 44 : 34,
            color: activo ? paleta.acentoTexto : paleta.cabecera,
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
    );
  }
}
