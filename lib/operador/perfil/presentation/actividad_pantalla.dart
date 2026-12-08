import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';

/// Hectáreas por mes del proveedor. Salen del perfil: allí solo queda el
/// enlace «Hectáreas». Página del perfil ([PaginaPerfilCampo]): el gráfico
/// (`BarrasMesCampo`, el mismo de «Mis solicitudes» del cliente, con el valor
/// sobre cada barra) en una tarjeta.
class ActividadPantalla extends StatelessWidget {
  const ActividadPantalla({required this.meses, super.key});

  final List<HectareasMensuales> meses;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    Widget titulo(String s) => Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
      child: TituloSeccionPaginaCampo(titulo: s),
    );
    return PaginaPerfilCampo(
      titulo: t.perfilPilActividad,
      cuerpo: ListView(
        padding: PaginaPerfilCampo.relleno,
        children: EntradaCampo.escalonar([
          titulo(t.perfilProveedorHectareasMes),
          if (meses.every((m) => m.hectareas.sign <= 0))
            Text(
              t.perfilProveedorHectareasMesVacio,
              style: EscalaPaginaCampo.cuerpo(context),
            )
          else
            TarjetaPaginaCampo(
              child: BarrasMesCampo(
                altoBarra: BarrasMesCampo.altoPorDefecto * 2,
                meses: [
                  for (final m in meses)
                    BarraMesCampo(
                      etiqueta: m.etiqueta,
                      valor: m.hectareas,
                      texto: FormatoMarketplace.hectareasNumero(m.hectareas),
                    ),
                ],
                etiquetaSemantica: t.proveedorPerfilGraficoBarras(
                  [
                    for (final m in meses)
                      '${m.etiqueta} ${FormatoMarketplace.hectareas(m.hectareas)}',
                  ].join(', '),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
