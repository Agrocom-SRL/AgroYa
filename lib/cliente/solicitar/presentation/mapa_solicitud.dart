import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/mapa_google_campo.dart';
import '../../../nucleo/marketplace/ui/mapa_no_disponible_campo.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';

part 'mapa_solicitud_google.dart';

/// Mapa del paso «Terreno»: muestra las propiedades guardadas como pines para
/// elegir una con un toque, y deja marcar con un punto la ubicación de una
/// propiedad nueva. El punto se puede volver a tocar para moverlo.
///
/// Se dibuja sobre Google Maps ([_MapaSolicitudGoogle]); sin Google Maps
/// (sin clave, fuera de Android e iOS, en pruebas) muestra la tarjeta «Mapa
/// no disponible», con la insignia de superficie encima.
class MapaSolicitud extends StatelessWidget {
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

  /// Encuadre de las propiedades dentro del mapa.
  static const _relleno = EdgeInsets.fromLTRB(40, 72, 40, 40);

  /// Lo que tiene que quedar a la vista: la propiedad elegida o, si no hay
  /// ninguna, todas las del cliente.
  List<GeoPunto> _puntosDeEncuadre() {
    final elegido = seleccionado;
    if (elegido != null) return [elegido.centro];
    return [for (final l in lotes) l.centro];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final elegido = marcando ? null : seleccionado;
    final conGoogle = ConfiguracionMapa.usaGoogle();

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
          if (conGoogle)
            ClipRect(
              child: _MapaSolicitudGoogle(
                lotes: lotes,
                elegido: elegido,
                ubicacion: ubicacion,
                marcando: marcando,
                editable: editable,
                puntosDeEncuadre: _puntosDeEncuadre(),
                relleno: _relleno,
                alSeleccionar: alSeleccionar,
                alMarcar: alMarcar,
              ),
            )
          else
            const MapaNoDisponibleCampo(),
          if (superficie != null)
            Positioned(
              top: EspaciadoCampo.m,
              left: EspaciadoCampo.m,
              right: EspaciadoCampo.m,
              child: Align(
                alignment: Alignment.topLeft,
                child: _InsigniaSuperficie(superficie!),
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
