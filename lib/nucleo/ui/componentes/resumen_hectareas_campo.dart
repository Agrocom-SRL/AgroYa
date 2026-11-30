import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'cifra_campo.dart';

/// Molécula «resumen de hectáreas» para el pie de `CabeceraVerdeCampo`:
/// cuánto lleva fumigado alguien («Fumigado con DronAgro · 520 ha · en 4
/// servicios») y, si lo hay, un gráfico bajo a la derecha (normalmente
/// `BarrasMesCampo(sobreCabecera: true)`).
///
/// Tres niveles: el rótulo en 12/600, la cifra protagonista en mono 26/700
/// con la unidad en 12 y el detalle en 13/500. Todo el texto va en los
/// colores de la cabecera. Con el texto ampliado (desde 1,3) o en un ancho
/// estrecho, el gráfico baja bajo la cifra en vez de apretarla.
///
/// El rótulo, la cifra y el detalle se anuncian juntos; el gráfico trae su
/// propia semántica. No calcula: la cifra llega formateada.
class ResumenHectareasCampo extends StatelessWidget {
  const ResumenHectareasCampo({
    required this.etiqueta,
    required this.cifra,
    this.unidad = 'ha',
    this.detalle,
    this.grafico,
    super.key,
  });

  /// «Fumigado con DronAgro».
  final String etiqueta;

  /// La cifra ya formateada («520», «85,5»).
  final String cifra;
  final String unidad;

  /// «en 4 servicios».
  final String? detalle;

  /// Gráfico a la derecha (o debajo, apilado).
  final Widget? grafico;

  /// Desde esta escala de texto el gráfico baja bajo la cifra.
  static const double escalaApilada = 1.3;

  /// Por debajo de este ancho el gráfico baja bajo la cifra.
  static const double anchoMinimoEnFila = 280;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final escala = MediaQuery.textScalerOf(context).scale(10) / 10;
    final textos = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            etiqueta,
            style: TipografiaCampo.minimo.copyWith(
              color: paleta.sobreCabeceraSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          CifraCampo(
            valor: cifra,
            unidad: unidad,
            estilo: TipografiaCampo.cifraGrande,
            color: paleta.sobreCabecera,
          ),
          if (detalle != null)
            Text(
              detalle!,
              style: TipografiaCampo.ayuda.copyWith(
                color: paleta.sobreCabeceraSecundario,
              ),
            ),
        ],
      ),
    );
    if (grafico == null) return textos;
    return LayoutBuilder(
      builder: (context, restricciones) {
        final apilado =
            escala >= escalaApilada ||
            restricciones.maxWidth < anchoMinimoEnFila;
        if (apilado) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              textos,
              const SizedBox(height: EspaciadoCampo.m),
              grafico!,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            textos,
            const SizedBox(width: EspaciadoCampo.l),
            Expanded(child: grafico!),
          ],
        );
      },
    );
  }
}
