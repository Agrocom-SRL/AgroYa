import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Un mes del gráfico de [BarrasMesCampo]: su rótulo («Oct»), el valor
/// exacto (para la proporción de la barra) y el valor ya formateado que se
/// escribe sobre ella («85,5»).
class BarraMesCampo {
  const BarraMesCampo({
    required this.etiqueta,
    required this.valor,
    required this.texto,
  });

  final String etiqueta;
  final Decimal valor;
  final String texto;
}

/// Molécula «barras por mes»: un gráfico bajo (40 de barra) con el valor de
/// cada mes escrito sobre su barra y el mes debajo. Un mes en cero no lleva
/// barra ni cifra: solo una raya de base, así no se lee como un dato.
///
/// El último mes (el actual) va destacado: en ámbar sobre la cabecera
/// ([sobreCabecera], 5,8:1 contra green-900) y en el color de cabecera sobre
/// una superficie; los demás en el verde secundario de la cabecera o en el
/// acento. El valor y el mes van siempre en texto: el color no es el único
/// portador del dato.
///
/// Se anuncia como un solo bloque con [etiquetaSemantica] («Hectáreas
/// fumigadas por mes: Jun 0 ha, …»). Con el texto muy ampliado, cada rótulo
/// se achica para caber en su columna: el dato completo lo dicen la
/// semántica y el total que acompaña al gráfico.
///
/// No calcula: la proporción sale de los [BarraMesCampo.valor] y solo se
/// convierte a `double` para dibujar (ADR 0002).
class BarrasMesCampo extends StatelessWidget {
  const BarrasMesCampo({
    required this.meses,
    required this.etiquetaSemantica,
    this.sobreCabecera = false,
    this.altoBarra = altoPorDefecto,
    super.key,
  });

  final List<BarraMesCampo> meses;
  final String etiquetaSemantica;

  /// Colores para ir sobre la banda de `CabeceraVerdeCampo`.
  final bool sobreCabecera;

  /// Alto de la barra del mes con más valor.
  final double altoBarra;

  static const double altoPorDefecto = 40;

  /// Ancho máximo de una barra.
  static const double anchoBarra = 18;

  /// Alto de la raya de un mes sin valor.
  static const double altoBase = 2;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final maximo = meses.fold<Decimal>(
      Decimal.zero,
      (a, m) => m.valor > a ? m.valor : a,
    );
    final colorBarra = sobreCabecera
        ? paleta.sobreCabeceraSecundario
        : paleta.acento;
    final colorDestacado = sobreCabecera ? paleta.ambar : paleta.cabecera;
    final colorCifra = sobreCabecera ? paleta.sobreCabecera : paleta.texto;
    final colorMes = sobreCabecera
        ? paleta.sobreCabeceraSecundario
        : paleta.textoSecundario;
    final colorMesActual = sobreCabecera ? paleta.sobreCabecera : paleta.texto;
    final colorBase =
        (sobreCabecera ? paleta.sobreCabeceraSecundario : paleta.borde)
            .withValues(alpha: sobreCabecera ? 0.5 : 1);

    return Semantics(
      container: true,
      label: etiquetaSemantica,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < meses.length; i++)
            Expanded(
              child: _Columna(
                mes: meses[i],
                fraccion: maximo == Decimal.zero
                    ? 0
                    : (meses[i].valor / maximo).toDouble(),
                altoBarra: altoBarra,
                actual: i == meses.length - 1,
                colorBarra: i == meses.length - 1 ? colorDestacado : colorBarra,
                colorCifra: colorCifra,
                colorMes: i == meses.length - 1 ? colorMesActual : colorMes,
                colorBase: colorBase,
              ),
            ),
        ],
      ),
    );
  }
}

class _Columna extends StatelessWidget {
  const _Columna({
    required this.mes,
    required this.fraccion,
    required this.altoBarra,
    required this.actual,
    required this.colorBarra,
    required this.colorCifra,
    required this.colorMes,
    required this.colorBase,
  });

  final BarraMesCampo mes;
  final double fraccion;
  final double altoBarra;
  final bool actual;
  final Color colorBarra;
  final Color colorCifra;
  final Color colorMes;
  final Color colorBase;

  @override
  Widget build(BuildContext context) {
    final conValor = mes.valor > Decimal.zero;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (conValor) ...[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                mes.texto,
                maxLines: 1,
                style: TipografiaCampo.cifraContador.copyWith(
                  color: colorCifra,
                ),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
          ],
          Container(
            width: conValor ? BarrasMesCampo.anchoBarra : double.infinity,
            height: conValor
                ? math.max(EspaciadoCampo.xs, altoBarra * fraccion)
                : BarrasMesCampo.altoBase,
            decoration: BoxDecoration(
              color: conValor ? colorBarra : colorBase,
              borderRadius: conValor
                  ? const BorderRadius.vertical(
                      top: Radius.circular(RadioCampo.xs),
                    )
                  : BorderRadius.circular(RadioCampo.capsula),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              mes.etiqueta,
              maxLines: 1,
              style: TipografiaCampo.minimo.copyWith(
                color: colorMes,
                fontWeight: actual ? FontWeight.w800 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
