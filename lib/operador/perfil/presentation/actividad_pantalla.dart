import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';

/// Hectáreas por mes del proveedor. Salen del perfil: allí solo queda el
/// enlace «Hectáreas». Página del perfil ([PaginaPerfilCampo]): el gráfico
/// (`BarrasMesCampo`, el mismo de «Mis solicitudes» del cliente, con el valor
/// sobre cada barra) en una tarjeta, con el total. Sin hectáreas, una
/// ilustración explica qué se verá y [alVerSolicitudes] lleva a buscarlas.
class ActividadPantalla extends StatelessWidget {
  const ActividadPantalla({
    required this.meses,
    this.alVerSolicitudes,
    super.key,
  });

  final List<HectareasMensuales> meses;
  final VoidCallback? alVerSolicitudes;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    Widget titulo(String s) => Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
      child: TituloSeccionPaginaCampo(titulo: s),
    );
    final total = meses.fold(Decimal.zero, (a, m) => a + m.hectareas);
    if (total.sign <= 0) {
      return PaginaPerfilCampo(
        titulo: t.perfilPilActividad,
        cuerpo: EstadoVacioMarketplace(
          key: const Key('hectareas-vacio'),
          icono: Icons.map_outlined,
          ilustracion: IlustracionCampo.vacioMapaOperador,
          titulo: t.perfilProveedorHectareasVacioTitulo,
          detalle: t.perfilProveedorHectareasVacioDetalle,
          etiquetaAccion: alVerSolicitudes == null
              ? null
              : t.perfilProveedorHectareasVerSolicitudes,
          alAccion: alVerSolicitudes,
        ),
      );
    }
    return PaginaPerfilCampo(
      titulo: t.perfilPilActividad,
      cuerpo: ListView(
        padding: PaginaPerfilCampo.relleno,
        children: EntradaCampo.escalonar([
          titulo(t.perfilProveedorHectareasMes),
          Padding(
            padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
            child: Text(
              t.perfilProveedorHectareasTotal(
                FormatoMarketplace.hectareas(total),
                meses.length,
              ),
              style: EscalaPaginaCampo.cuerpo(context),
            ),
          ),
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
