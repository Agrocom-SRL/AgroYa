import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/mapa_google_campo.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';

part 'mapa_solicitud_google.dart';

LatLng _ll(GeoPunto p) => LatLng(p.latitud, p.longitud);
GeoPunto _geo(LatLng p) => GeoPunto(p.latitude, p.longitude);

/// Centro del área agrícola de Santa Cruz: donde abre el mapa cuando el
/// cliente todavía no tiene propiedades ni marcó ninguna ubicación.
const _centroPorDefecto = LatLng(-17.2, -62.65);

/// Mapa del paso «Terreno»: muestra las propiedades guardadas como pines para
/// elegir una con un toque, y deja marcar con un punto la ubicación de una
/// propiedad nueva. El punto se puede volver a tocar para moverlo.
///
/// Se dibuja sobre Google Maps ([_MapaSolicitudGoogle]); sin Google Maps
/// (sin clave, fuera de Android e iOS, en pruebas), con `flutter_map` como
/// respaldo.
class MapaSolicitud extends StatefulWidget {
  const MapaSolicitud({
    required this.lotes,
    this.seleccionado,
    this.ubicacion,
    this.marcando = false,
    this.superficie,
    this.editable = true,
    this.alSeleccionar,
    this.alMarcar,
    super.key,
  });

  final List<Lote> lotes;
  final Lote? seleccionado;

  /// Punto de la propiedad nueva.
  final GeoPunto? ubicacion;

  /// Con `true` cada toque en el mapa marca el punto de la propiedad nueva.
  final bool marcando;

  /// Superficie ya formateada («85,5 ha») para la insignia del mapa.
  final String? superficie;

  /// Con `false` el mapa solo muestra: ni se mueve ni recibe toques.
  final bool editable;
  final ValueChanged<Lote>? alSeleccionar;
  final ValueChanged<GeoPunto>? alMarcar;

  @override
  State<MapaSolicitud> createState() => _MapaSolicitudState();
}

class _MapaSolicitudState extends State<MapaSolicitud>
    with SingleTickerProviderStateMixin {
  final _controlador = MapController();
  late final AnimationController _vuelo = AnimationController(
    vsync: this,
    duration: MovimientoCampo.lenta,
  );
  LatLngTween? _centro;
  Tween<double>? _zoom;

  static const _relleno = EdgeInsets.fromLTRB(40, 72, 40, 40);

  @override
  void initState() {
    super.initState();
    _vuelo.addListener(_avanzarVuelo);
  }

  @override
  void didUpdateWidget(MapaSolicitud anterior) {
    super.didUpdateWidget(anterior);
    // Sobre Google Maps el encuadre lo hace su propio estado.
    if (ConfiguracionMapa.usaGoogle()) return;
    final cambioLote = widget.seleccionado?.id != anterior.seleccionado?.id;
    if (cambioLote && !widget.marcando) {
      final puntos = _puntosDeEncuadre();
      if (puntos.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _encuadrar(puntos);
        });
      }
    }
  }

  @override
  void dispose() {
    _vuelo.dispose();
    _controlador.dispose();
    super.dispose();
  }

  /// Lo que tiene que quedar a la vista: el lote elegido o, si no hay
  /// ninguno, todas las propiedades del cliente.
  List<GeoPunto> _puntosDeEncuadre() {
    final elegido = widget.seleccionado;
    if (elegido != null) return elegido.poligono;
    return [for (final l in widget.lotes) ...l.poligono];
  }

  CameraFit _ajuste(List<GeoPunto> puntos) => CameraFit.coordinates(
    coordinates: [for (final p in puntos) _ll(p)],
    padding: _relleno,
    maxZoom: 16.5,
  );

  /// Lleva la cámara al encuadre nuevo. El desplazamiento explica qué lote
  /// quedó elegido; con movimiento reducido el cambio es instantáneo.
  void _encuadrar(List<GeoPunto> puntos) {
    final camara = _controlador.camera;
    final destino = _ajuste(puntos).fit(camara);
    if (MovimientoCampo.reducido(context)) {
      _controlador.move(destino.center, destino.zoom);
      return;
    }
    _centro = LatLngTween(begin: camara.center, end: destino.center);
    _zoom = Tween(begin: camara.zoom, end: destino.zoom);
    _vuelo.forward(from: 0);
  }

  void _avanzarVuelo() {
    final centro = _centro;
    final zoom = _zoom;
    if (centro == null || zoom == null) return;
    final t = MovimientoCampo.movimiento.transform(_vuelo.value);
    _controlador.move(centro.transform(t), zoom.transform(t));
  }

  void _alTocar(LatLng punto) {
    final geo = _geo(punto);
    if (widget.marcando) {
      HapticaCampo.seleccion();
      widget.alMarcar?.call(geo);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final marcando = widget.marcando;
    final teselas = ConfiguracionMapa.teselas;
    final puntosIniciales = _puntosDeEncuadre();
    final elegido = marcando ? null : widget.seleccionado;

    // El doble toque para acercar retrasa 250 ms cada toque simple. Aquí un
    // toque elige un lote o marca el punto y tiene que responder al
    // instante; para acercar queda el gesto de pellizco.
    const gestos =
        InteractiveFlag.all &
        ~InteractiveFlag.rotate &
        ~InteractiveFlag.doubleTapZoom &
        ~InteractiveFlag.doubleTapDragZoom;

    return Semantics(
      container: true,
      label: marcando
          ? l10n.solicitarMapaParaMarcarUbicacion
          : elegido != null
          ? l10n.solicitarMapaLoteElegido(elegido.nombre, elegido.ubicacion)
          : l10n.solicitarMapaTusLotesToca,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ConfiguracionMapa.usaGoogle())
            ClipRect(
              child: _MapaSolicitudGoogle(
                lotes: widget.lotes,
                elegido: elegido,
                ubicacion: widget.ubicacion,
                marcando: marcando,
                editable: widget.editable,
                puntosDeEncuadre: puntosIniciales,
                relleno: _relleno,
                alSeleccionar: widget.alSeleccionar,
                alMarcar: widget.alMarcar,
              ),
            )
          else
            ClipRect(
              child: FlutterMap(
                mapController: _controlador,
                options: MapOptions(
                  backgroundColor: ConfiguracionMapa.fondo(paleta),
                  initialCenter: widget.ubicacion != null
                      ? _ll(widget.ubicacion!)
                      : _centroPorDefecto,
                  initialZoom: widget.ubicacion != null ? 14 : 9,
                  initialCameraFit:
                      widget.ubicacion == null && puntosIniciales.length > 1
                      ? _ajuste(puntosIniciales)
                      : null,
                  interactionOptions: InteractionOptions(
                    flags: widget.editable ? gestos : InteractiveFlag.none,
                  ),
                  onTap: widget.editable ? (_, punto) => _alTocar(punto) : null,
                ),
                children: [
                  if (teselas)
                    TileLayer(
                      urlTemplate: ConfiguracionMapa.urlTeselas,
                      userAgentPackageName: ConfiguracionMapa.agenteUsuario,
                    ),
                  MarkerLayer(
                    markers: [
                      for (final l in widget.lotes)
                        Marker(
                          key: ValueKey('pin-lote-${l.id}'),
                          point: _ll(l.centro),
                          width: ObjetivoTactilCampo.guantes,
                          height: ObjetivoTactilCampo.guantes,
                          alignment: Alignment.topCenter,
                          child: _Pin(
                            activo: l.id == elegido?.id,
                            apagado: marcando,
                            etiqueta: l.nombre,
                            alToque: marcando
                                ? null
                                : () {
                                    HapticaCampo.seleccion();
                                    widget.alSeleccionar?.call(l);
                                  },
                          ),
                        ),
                      if (widget.ubicacion != null)
                        Marker(
                          key: const ValueKey('pin-nuevo'),
                          point: _ll(widget.ubicacion!),
                          width: ObjetivoTactilCampo.guantes,
                          height: ObjetivoTactilCampo.guantes,
                          alignment: Alignment.topCenter,
                          child: _Pin(
                            activo: true,
                            etiqueta: l10n.solicitarUbicacionMarcada,
                          ),
                        ),
                    ],
                  ),
                  if (teselas)
                    // La atribución legal no escala con el texto del sistema:
                    // a 200 % su fila se salía del mapa.
                    MediaQuery.withNoTextScaling(
                      child: SimpleAttributionWidget(
                        source: const Text('OpenStreetMap'),
                        backgroundColor: paleta.superficie,
                      ),
                    ),
                ],
              ),
            ),
          if (widget.superficie != null)
            Positioned(
              top: EspaciadoCampo.m,
              left: EspaciadoCampo.m,
              right: EspaciadoCampo.m,
              child: Align(
                alignment: Alignment.topLeft,
                child: _InsigniaSuperficie(widget.superficie!),
              ),
            ),
        ],
      ),
    );
  }
}

/// Superficie del lote, en grande, sobre el mapa.
class _InsigniaSuperficie extends StatelessWidget {
  const _InsigniaSuperficie(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Semantics(
      liveRegion: true,
      label: l10n.solicitarSuperficie(texto),
      child: ExcludeSemantics(
        child: AnimatedSwitcher(
          duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
          child: Container(
            key: ValueKey(texto),
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.l,
              vertical: EspaciadoCampo.s,
            ),
            decoration: BoxDecoration(
              color: paleta.superficie,
              borderRadius: BorderRadius.circular(RadioCampo.capsula),
              border: Border.all(color: paleta.borde),
              boxShadow: ElevacionCampo.sombras(paleta, 2),
            ),
            // El dato ya es grande: con el texto muy ampliado no crece más,
            // para no tapar el lote que describe.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  texto,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pin de una propiedad: la punta queda sobre el punto. El elegido va en
/// verde de marca; el resto, en gris.
class _Pin extends StatelessWidget {
  const _Pin({
    required this.activo,
    required this.etiqueta,
    this.apagado = false,
    this.alToque,
  });

  final bool activo;
  final bool apagado;
  final String etiqueta;
  final VoidCallback? alToque;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Semantics(
      label: etiqueta,
      button: alToque != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alToque,
        child: Icon(
          Icons.location_on_rounded,
          size: activo ? 48 : 40,
          color: activo
              ? paleta.acentoTexto
              : paleta.textoSecundario.withValues(alpha: apagado ? 0.5 : 1),
          shadows: [
            Shadow(
              color: paleta.texto.withValues(alpha: 0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
    );
  }
}
