import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/capa_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agroya/nucleo/ubicacion/domain/servicio_ubicacion.dart';
import 'package:agroya/operador/negociacion/presentation/distancia_al_lote_vista.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';

/// El mapa del lote a pantalla completa, con los controles del mapa del
/// cliente al lado táctil del operador: «Cerrar el mapa» arriba a la
/// izquierda, acercar, alejar y centrar en el lote a la derecha, y la
/// distancia al lote en una franja inferior.
class MapaLoteCompletoPantalla extends StatelessWidget {
  const MapaLoteCompletoPantalla({
    required this.lote,
    required this.servicioUbicacion,
    this.centro,
    super.key,
  });

  final Lote lote;

  /// Punto al que se mide la distancia; por defecto, el centro del lote.
  final GeoPunto? centro;
  final ServicioUbicacion servicioUbicacion;

  /// Abre el mapa en pantalla completa con una transición corta.
  static Future<void> abrir(
    BuildContext context, {
    required Lote lote,
    required ServicioUbicacion servicioUbicacion,
    GeoPunto? centro,
  }) => Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: MovimientoCampo.duracion(
        context,
        MovimientoCampo.media,
      ),
      reverseTransitionDuration: MovimientoCampo.duracion(
        context,
        MovimientoCampo.rapida,
      ),
      pageBuilder: (_, _, _) => MapaLoteCompletoPantalla(
        lote: lote,
        centro: centro,
        servicioUbicacion: servicioUbicacion,
      ),
      transitionsBuilder: (_, animacion, _, hijo) => FadeTransition(
        opacity: CurvedAnimation(
          parent: animacion,
          curve: MovimientoCampo.entrada,
        ),
        child: hijo,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final lado = ladoTactilOperador(context);
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: AmbitoMapaCampo(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Semantics(
                      label: l10n.mapaCompletoTitulo,
                      child: MapaLote(lotes: [lote], seleccionado: lote),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.all(EspaciadoCampo.l),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ControlMapaCampo(
                            key: const ValueKey('mapa-cerrar'),
                            icono: Icons.close_rounded,
                            tooltip: l10n.mapaCerrarCompleto,
                            onPressed: () => Navigator.of(context).maybePop(),
                            lado: lado,
                          ),
                          const Spacer(),
                          Column(
                            children: [
                              BotonCapaMapaCampo(lado: lado),
                              if (ConfiguracionMapa.usaGoogle())
                                const SizedBox(height: EspaciadoCampo.s),
                              ControlesZoomMapaCampo(lado: lado),
                              const SizedBox(height: EspaciadoCampo.s),
                              Builder(
                                builder: (context) => ControlMapaCampo(
                                  key: const ValueKey('mapa-recentrar'),
                                  icono: Icons.center_focus_strong_rounded,
                                  tooltip: l10n.mapaExpandibleRecentrar,
                                  onPressed: () => AmbitoMapaCampo.de(
                                    context,
                                  )?.irA(centro ?? lote.centro, 14),
                                  lado: lado,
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
            DecoratedBox(
              decoration: BoxDecoration(
                color: paleta.superficie,
                border: Border(top: BorderSide(color: paleta.borde)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(EspaciadoCampo.l),
                  child: DistanciaAlLoteVista(
                    lote: centro ?? lote.centro,
                    servicio: servicioUbicacion,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
