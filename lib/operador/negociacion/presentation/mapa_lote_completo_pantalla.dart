import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/capa_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_abrir_en_maps_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';

/// El mapa del lote a pantalla completa, con los controles del mapa del
/// cliente al lado táctil del operador: «Cerrar el mapa» arriba a la
/// izquierda, acercar, alejar y centrar en el lote a la derecha.
class MapaLoteCompletoPantalla extends StatelessWidget {
  const MapaLoteCompletoPantalla({required this.lote, this.centro, super.key});

  final Lote lote;

  /// Punto al que centra el botón; por defecto, el centro del lote.
  final GeoPunto? centro;

  /// Abre el mapa en pantalla completa con una transición corta.
  static Future<void> abrir(
    BuildContext context, {
    required Lote lote,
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
      pageBuilder: (_, _, _) =>
          MapaLoteCompletoPantalla(lote: lote, centro: centro),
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
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.all(EspaciadoCampo.l),
                        child: BotonAbrirEnMapsCampo(
                          punto: centro ?? lote.centro,
                          anchoCompleto: false,
                        ),
                      ),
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
          ],
        ),
      ),
    );
  }
}
