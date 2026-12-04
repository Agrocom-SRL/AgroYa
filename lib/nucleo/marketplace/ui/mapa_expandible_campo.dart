import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import '../../ui/transiciones_campo.dart';
import '../dominio/dominio.dart';
import 'ambito_mapa_campo.dart';
import 'mapa_lote.dart';

/// Mapa con expansión a pantalla completa, reutilizable por `cliente` y
/// `operador`: la miniatura vive dentro de una tarjeta (oferta, seguimiento
/// del servicio) y un toque la lleva a una página propia con el mismo mapa
/// más grande, controles de zoom y recentrado accesibles (48 px) y un botón
/// de cerrar. La transición es [TransicionesCampo.modal] (entra desde abajo
/// con un fundido): explica que la pantalla nueva es la continuación de la
/// miniatura, sin decorar. Un botón visible de 48 arriba a la derecha
/// («Ver el mapa en pantalla completa») dice que el mapa se agranda.
///
/// No usa `Hero` sobre el mapa interactivo: `FlutterMap` adjunta su propio
/// `MapController` al montarse, y el vuelo de un `Hero` puede montar el
/// mismo subárbol dos veces a la vez (una para medirlo, otra para la
/// posición final) — con un `MapController` de por medio eso termina en un
/// `setState` durante el build de la otra instancia. Una miniatura no
/// interactiva más una transición con intención evita el riesgo sin perder
/// la sensación de "la miniatura se agranda".
///
/// No guarda ninguna posición: solo pinta lo que ya recibió en [posicionDron]
/// y [lotes] (invariante de privacidad de ubicación de `CLAUDE.md`).
class MapaExpandibleCampo extends StatelessWidget {
  const MapaExpandibleCampo({
    required this.lotes,
    this.seleccionado,
    this.posicionDron,
    this.trazado = const [],
    this.altoMiniatura = 180,
    this.radio = RadioCampo.media,
    super.key,
  });

  final List<Lote> lotes;
  final Lote? seleccionado;
  final GeoPunto? posicionDron;
  final List<GeoPunto> trazado;
  final double altoMiniatura;
  final double radio;

  /// Abre el mapa a pantalla completa sin miniatura: para una pantalla que
  /// ya pinta su propio mapa (p. ej. a sangre bajo una hoja) y solo
  /// necesita la página grande con zoom, recentrado y cerrar.
  static Future<void> abrir(
    BuildContext context, {
    required List<Lote> lotes,
    Lote? seleccionado,
    GeoPunto? posicionDron,
    List<GeoPunto> trazado = const [],
  }) => Navigator.of(context).push(
    TransicionesCampo.modal<void>(
      (context) => _MapaPantallaCompletaCampo(
        lotes: lotes,
        seleccionado: seleccionado,
        posicionDron: posicionDron,
        trazado: trazado,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void abrir() => MapaExpandibleCampo.abrir(
      context,
      lotes: lotes,
      seleccionado: seleccionado,
      posicionDron: posicionDron,
      trazado: trazado,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: Stack(
        children: [
          SizedBox(
            height: altoMiniatura,
            width: double.infinity,
            child: IgnorePointer(
              child: MapaLote(
                lotes: lotes,
                seleccionado: seleccionado,
                posicionDron: posicionDron,
                trazado: trazado,
                interactivo: false,
              ),
            ),
          ),
          Positioned.fill(
            // Para el lector de pantalla basta el botón visible.
            child: ExcludeSemantics(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: abrir),
              ),
            ),
          ),
          // El botón visible dice que el mapa se agranda; toda la miniatura
          // también lo abre.
          Positioned(
            top: EspaciadoCampo.s,
            right: EspaciadoCampo.s,
            child: ControlMapaCampo(
              icono: Icons.open_in_full_rounded,
              tooltip: l10n.mapaExpandibleAbrir,
              onPressed: abrir,
            ),
          ),
        ],
      ),
    );
  }
}

/// La página grande: el mapa dentro de un [AmbitoMapaCampo], que da el zoom
/// con límites (y sin animar con «reducir movimiento») a
/// [ControlesZoomMapaCampo].
class _MapaPantallaCompletaCampo extends StatelessWidget {
  const _MapaPantallaCompletaCampo({
    required this.lotes,
    required this.seleccionado,
    required this.posicionDron,
    required this.trazado,
  });

  final List<Lote> lotes;
  final Lote? seleccionado;
  final GeoPunto? posicionDron;
  final List<GeoPunto> trazado;

  void _recentrar(MapController controlador) {
    final puntos = [for (final l in lotes) ...l.poligono, ?posicionDron];
    if (puntos.isEmpty) return;
    controlador.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final p in puntos) LatLng(p.latitud, p.longitud)],
        padding: const EdgeInsets.all(40),
        maxZoom: 16.5,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: AmbitoMapaCampo(
        child: Builder(
          builder: (context) => Stack(
            children: [
              Positioned.fill(
                child: MapaLote(
                  lotes: lotes,
                  seleccionado: seleccionado,
                  posicionDron: posicionDron,
                  trazado: trazado,
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(EspaciadoCampo.l),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ControlMapaCampo(
                        icono: Icons.close_rounded,
                        tooltip: l10n.mapaExpandibleCerrar,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      Column(
                        children: [
                          const ControlesZoomMapaCampo(),
                          const SizedBox(height: EspaciadoCampo.s),
                          ControlMapaCampo(
                            icono: Icons.my_location_rounded,
                            tooltip: l10n.mapaExpandibleRecentrar,
                            onPressed: () => _recentrar(
                              AmbitoMapaCampo.de(context)!.controlador,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón redondo de 48 sobre un mapa (cerrar, acercar, alejar, recentrar,
/// ver a pantalla completa): superficie elevada con borde y el ícono en el
/// color del texto, con [tooltip] como etiqueta semántica. Sin [onPressed]
/// queda apagado (el zoom en su límite): ícono tenue y anunciado como
/// deshabilitado.
class ControlMapaCampo extends StatelessWidget {
  const ControlMapaCampo({
    required this.icono,
    required this.tooltip,
    required this.onPressed,
    this.lado = ObjetivoTactilCampo.minimo,
    this.sombra = false,
    super.key,
  });

  final IconData icono;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Sombra suave de tarjeta (`ElevacionCampo` nivel 2) para leerse sobre un
  /// mapa a sangre; en el oscuro de campo no hay sombras y basta el borde.
  final bool sombra;

  /// Lado del círculo: 48 en el cliente; el operador pasa 56 (guantes) o 72
  /// (modo campo).
  final double lado;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    // `DecoratedBox` y no `Container`: este convierte el borde en relleno y
    // el botón quedaría en 46, bajo el objetivo táctil de 48.
    return SizedBox.square(
      dimension: lado,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: paleta.superficieElevada,
          shape: BoxShape.circle,
          border: Border.all(color: paleta.bordeTarjeta),
          boxShadow: sombra ? ElevacionCampo.sombras(paleta, 2) : null,
        ),
        child: IconButton(
          icon: Icon(
            icono,
            color: onPressed == null
                ? paleta.textoSecundario.withValues(alpha: 0.45)
                : paleta.texto,
          ),
          tooltip: tooltip,
          onPressed: onPressed,
        ),
      ),
    );
  }
}
