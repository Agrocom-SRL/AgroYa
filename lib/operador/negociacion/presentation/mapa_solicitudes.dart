import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/colores_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_mi_ubicacion_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/capa_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';

part 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_google.dart';

/// Centro de Santa Cruz de la Sierra, para cuando todavía no hay solicitudes.
const _centroSantaCruz = LatLng(-17.7833, -63.1821);

/// ¿La solicitud deja de recibir ofertas hoy? Compara el día calendario de
/// `vence_en` con el de [ahora] (el reloj lo inyecta quien llama).
bool venceHoy(SolicitudAbierta s, DateTime ahora) {
  final v = s.venceEn?.toLocal();
  if (v == null) return false;
  final hoy = ahora.toLocal();
  return v.year == hoy.year && v.month == hoy.month && v.day == hoy.day;
}

/// ¿La solicitud pide atención? Urgente (lo declara el cliente y lo manda el
/// servidor) o que vence hoy. Es lo único del inicio del operador que va en
/// ámbar, junto al contador de la campana y la acción principal de la hoja.
bool pideAtencion(SolicitudAbierta s, DateTime ahora) =>
    s.urgente || venceHoy(s, ahora);

/// Mapa a sangre con un lote y un pin de precio por solicitud abierta.
///
/// Verde = abierta, ámbar = urgente o vence hoy (DESIGN.md §3, el 10 % de
/// ámbar del inicio). Un pin no se comunica solo con color: lleva el precio
/// escrito en mono y, si vence hoy, la palabra «hoy»; si es urgente, el
/// signo de admiración. Sobre las teselas va el velo `map-dim` para que se
/// lean. El pin elegido crece y lleva un anillo grueso en el color del texto.
///
/// Se dibuja sobre Google Maps ([_MapaSolicitudesGoogle]), como todos los
/// mapas de la app; sin Google Maps (sin clave, fuera de Android e iOS) o
/// sin teselas (en las pruebas, donde una vista de plataforma no se dibuja),
/// con el respaldo `flutter_map`.
class MapaSolicitudes extends StatelessWidget {
  const MapaSolicitudes({
    required this.solicitudes,
    required this.alSeleccionar,
    this.seleccionada,
    this.conTeselas,
    this.ahora,
    this.relleno = const EdgeInsets.all(EspaciadoCampo.xxxl),
    this.controlador,
    this.miUbicacion,
    this.tapadoAbajo = 0,
    super.key,
  });

  final List<SolicitudAbierta> solicitudes;
  final int? seleccionada;
  final ValueChanged<SolicitudAbierta> alSeleccionar;
  final bool? conTeselas;

  /// Reloj para decidir qué vence hoy; por defecto, la hora del dispositivo.
  final DateTime? ahora;

  /// Margen que se reserva al encuadrar (la búsqueda y la hoja inferior
  /// tapan parte del mapa).
  final EdgeInsets relleno;

  /// Para mover la cámara (p. ej. al centrar en la ubicación del operador); sin
  /// él, el del `AmbitoMapaCampo` que lo contenga.
  final MapController? controlador;

  /// Dónde está el operador, solo si lo pidió con «Usar mi ubicación». Vive en
  /// memoria de la pantalla: no se guarda ni se envía.
  final LatLng? miUbicacion;

  /// Cuánto del borde inferior tapa lo que va encima (la esquina de la hoja):
  /// con Google Maps, el logo y el encuadre quedan por encima.
  final double tapadoAbajo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final teselas = conTeselas ?? ConfiguracionMapa.teselas;
    final hoy = ahora ?? DateTime.now();
    final ubicadas = [
      for (final s in solicitudes)
        if (s.ubicacion != null) s,
    ];
    if (ConfiguracionMapa.usaGoogle(conTeselas)) {
      return Semantics(
        label: l10n.proveedorNegociacionMapaSemantica(ubicadas.length),
        child: ClipRect(
          child: _MapaSolicitudesGoogle(
            solicitudes: ubicadas,
            seleccionada: seleccionada,
            ahora: hoy,
            relleno: relleno,
            tapadoAbajo: tapadoAbajo,
            miUbicacion: miUbicacion,
            alSeleccionar: alSeleccionar,
          ),
        ),
      );
    }
    final puntos = [
      for (final s in ubicadas)
        LatLng(s.ubicacion!.latitud, s.ubicacion!.longitud),
    ];
    return Semantics(
      label: l10n.proveedorNegociacionMapaSemantica(ubicadas.length),
      child: ClipRect(
        child: FlutterMap(
          // Dentro de un `AmbitoMapaCampo` (el mapa con hoja), toma su
          // controlador: así el zoom y «mi ubicación» mueven este mapa.
          mapController:
              controlador ?? AmbitoMapaCampo.de(context)?.controlador,
          options: MapOptions(
            backgroundColor: ConfiguracionMapa.fondo(paleta),
            initialCenter: _centroSantaCruz,
            initialZoom: 6.2,
            minZoom: AmbitoMapaCampo.zoomMinimo,
            maxZoom: AmbitoMapaCampo.zoomMaximo,
            initialCameraFit: puntos.length >= 2
                ? CameraFit.coordinates(
                    coordinates: puntos,
                    padding: relleno,
                    maxZoom: 11,
                  )
                : null,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            _Encuadre(puntos: puntos, relleno: relleno),
            if (teselas)
              TileLayer(
                urlTemplate: ConfiguracionMapa.urlTeselas,
                userAgentPackageName: ConfiguracionMapa.agenteUsuario,
              ),
            // Velo `map-dim`: va sobre las teselas y bajo lotes y pines.
            IgnorePointer(
              child: ColoredBox(
                color: ConfiguracionMapa.velo(paleta),
                child: const SizedBox.expand(),
              ),
            ),
            PolygonLayer(
              polygons: [
                for (final s in ubicadas)
                  _lote(s, paleta, pideAtencion(s, hoy), s.id == seleccionada),
              ],
            ),
            if (miUbicacion case final yo?)
              CapaMiUbicacionCampo(punto: GeoPunto(yo.latitude, yo.longitude)),
            _CapaMarcadores(
              solicitudes: ubicadas,
              seleccionada: seleccionada,
              ahora: hoy,
              alSeleccionar: alSeleccionar,
            ),
            if (teselas)
              MediaQuery.withNoTextScaling(
                child: const SimpleAttributionWidget(
                  source: Text('OpenStreetMap'),
                  backgroundColor: ColoresCampo.atribucionMapa,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// El contorno del lote: el polígono real si ya se conoce y, si no, la
  /// huella cuadrada de la misma superficie centrada en el punto. La huella
  /// solo se dibuja; ninguna cuenta de hectáreas sale de ella.
  Polygon _lote(
    SolicitudAbierta s,
    PaletaCampo paleta,
    bool atencion,
    bool activa,
  ) {
    final color = atencion ? paleta.ambar : paleta.acento;
    final puntos = s.terreno != null && s.terreno!.poligono.length >= 3
        ? [for (final p in s.terreno!.poligono) LatLng(p.latitud, p.longitud)]
        : _huella(s.ubicacion!, s.hectareas.toDouble());
    return Polygon(
      points: puntos,
      color: color.withValues(alpha: activa ? 0.38 : 0.22),
      borderColor: color,
      borderStrokeWidth: activa ? 4 : 2.5,
    );
  }

  static List<LatLng> _huella(GeoPunto c, double hectareas) {
    final mitad = math.sqrt(hectareas * 10000) / 2;
    final dLat = mitad / 111320;
    final dLon = mitad / (111320 * math.cos(c.latitud * math.pi / 180));
    return [
      LatLng(c.latitud - dLat, c.longitud - dLon),
      LatLng(c.latitud - dLat, c.longitud + dLon),
      LatLng(c.latitud + dLat, c.longitud + dLon),
      LatLng(c.latitud + dLat, c.longitud - dLon),
    ];
  }
}

/// Encuadra las solicitudes cuando llegan. El inicio monta el mapa mientras
/// todavía carga (sin pines), y el encuadre inicial de `MapOptions` solo
/// vale al crear el mapa: cuando pasan a haber dos o más puntos, la cámara
/// se ajusta. Mientras sigan siendo dos o más no se mueve sola: filtrar no
/// le cambia la vista a quien está mirando el mapa. No pinta nada.
class _Encuadre extends StatefulWidget {
  const _Encuadre({required this.puntos, required this.relleno});

  final List<LatLng> puntos;
  final EdgeInsets relleno;

  @override
  State<_Encuadre> createState() => _EncuadreState();
}

class _EncuadreState extends State<_Encuadre> {
  @override
  void didUpdateWidget(_Encuadre anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.puntos.length >= 2 || widget.puntos.length < 2) return;
    final controlador = MapController.of(context);
    final encuadre = CameraFit.coordinates(
      coordinates: widget.puntos,
      padding: widget.relleno,
      maxZoom: 11,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controlador.fitCamera(encuadre);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Capa de pines sin solapes. Con el zoom actual, cada pastilla que tapa a
/// otra ya colocada baja un paso hasta quedar libre; el orden es el de la
/// lista, así que el resultado es determinista. Se reconstruye con la
/// cámara: al acercar, los pines vuelven a su sitio.
class _CapaMarcadores extends StatelessWidget {
  const _CapaMarcadores({
    required this.solicitudes,
    required this.seleccionada,
    required this.ahora,
    required this.alSeleccionar,
  });

  final List<SolicitudAbierta> solicitudes;
  final int? seleccionada;
  final DateTime ahora;
  final ValueChanged<SolicitudAbierta> alSeleccionar;

  @override
  Widget build(BuildContext context) {
    final camara = MapCamera.of(context);
    final colocados = <Rect>[];
    final marcadores = <Marker>[];
    for (final s in solicitudes) {
      final punto = LatLng(s.ubicacion!.latitud, s.ubicacion!.longitud);
      final base = camara.latLngToScreenOffset(punto);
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
      marcadores.add(
        Marker(
          point: intentos == 0
              ? punto
              : camara.screenOffsetToLatLng(desplazado),
          width: _anchoMarcador,
          height: _altoMarcador,
          child: _Marcador(
            solicitud: s,
            activo: s.id == seleccionada,
            hoy: venceHoy(s, ahora),
            atencion: pideAtencion(s, ahora),
            alToque: () => alSeleccionar(s),
          ),
        ),
      );
    }
    return MarkerLayer(markers: marcadores);
  }
}

/// Medidas de la pastilla dibujada (con holgura) y del objetivo táctil.
const double _anchoPastilla = 92;
const double _altoPastilla = 30;
const double _anchoMarcador = 132;
// El objetivo táctil del pin es el de guantes (56), aunque se dibuje menor.
const double _altoMarcador = ObjetivoTactilCampo.guantes;
const int _maxIntentos = 12;

class _Marcador extends StatelessWidget {
  const _Marcador({
    required this.solicitud,
    required this.activo,
    required this.hoy,
    required this.atencion,
    required this.alToque,
  });

  final SolicitudAbierta solicitud;
  final bool activo;
  final bool hoy;

  /// Urgente o vence hoy: el pin va en ámbar.
  final bool atencion;
  final VoidCallback alToque;

  /// Cuánto crece el pin elegido.
  static const double _escalaActivo = 1.15;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final propia = solicitud.miNegociacion == MiNegociacion.vigente;
    final fondo = atencion ? paleta.ambar : paleta.acento;
    final tinta = atencion ? paleta.sobreAmbar : paleta.sobreAcento;
    // Chico, como un marcador de Apple Maps: cifra de 13 y relleno corto.
    final estilo = TipografiaCampo.cifraSecundaria.copyWith(
      fontWeight: FontWeight.w700,
      color: tinta,
    );
    // Los pines son la vista visual de la lista de la hoja inferior; quien
    // usa un lector de pantalla recorre las tarjetas, que dicen lo mismo y
    // abren el mismo detalle. Por eso no se anuncian dos veces.
    return ExcludeSemantics(
      child: GestureDetector(
        onTap: alToque,
        behavior: HitTestBehavior.opaque,
        child: MediaQuery.withNoTextScaling(
          child: SizedBox.expand(
            child: Center(
              // El elegido crece (no solo cambia de color); con «reducir
              // movimiento», de golpe.
              child: AnimatedScale(
                scale: activo ? _escalaActivo : 1,
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.rapida,
                ),
                curve: MovimientoCampo.entrada,
                // Con una fuente más ancha la pastilla se encoge, no desborda.
                child: FittedBox(
                  child: DecoratedBox(
                    key: ValueKey('pin-${solicitud.id}'),
                    decoration: BoxDecoration(
                      color: fondo,
                      borderRadius: BorderRadius.circular(RadioCampo.capsula),
                      // El anillo separa el pin del mapa; el del elegido es
                      // grueso y en el color del texto.
                      border: Border.all(
                        color: activo ? paleta.texto : paleta.superficie,
                        width: activo ? 2.5 : 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          blurRadius: 6,
                          color: ColoresCampo.sombraPastilla,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: EspaciadoCampo.s,
                        vertical: EspaciadoCampo.xs,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (solicitud.urgente || propia) ...[
                            Icon(
                              solicitud.urgente
                                  ? Icons.priority_high_rounded
                                  : Icons.handshake_rounded,
                              size: 13,
                              color: tinta,
                            ),
                            const SizedBox(width: EspaciadoCampo.xs),
                          ],
                          Text(
                            '${FormatoMarketplace.bs(solicitud.precioHaPropuesto)}'
                            '${hoy ? ' · hoy' : ''}',
                            style: estilo,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
