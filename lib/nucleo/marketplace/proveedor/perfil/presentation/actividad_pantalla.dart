import 'package:flutter/material.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../dominio/dominio.dart';
import '../../../ui/marketplace_ui.dart';

/// Hectáreas por mes y zonas de cobertura del proveedor. Salen del perfil:
/// allí solo queda el enlace «Hectáreas y zonas». Página del perfil
/// ([PaginaPerfilCampo]): el gráfico (`BarrasMesCampo`, el mismo de «Mis
/// solicitudes» del cliente, con el valor sobre cada barra) en una tarjeta
/// y las zonas en otra.
class ActividadPantalla extends StatelessWidget {
  const ActividadPantalla({
    required this.meses,
    required this.zonas,
    super.key,
  });

  final List<HectareasMensuales> meses;
  final List<String> zonas;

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
          const SizedBox(height: EspaciadoCampo.xl),
          titulo(t.perfilProveedorZonas),
          TarjetaPaginaCampo(
            child: Wrap(
              spacing: EspaciadoCampo.s,
              runSpacing: EspaciadoCampo.s,
              children: [
                for (final z in zonas)
                  ChipEstadoMarketplace(
                    etiqueta: z,
                    etiquetaSemantica: t.perfilProveedorZonaSemantica(z),
                    tono: TonoEstado.neutro,
                    icono: Icons.place_outlined,
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
