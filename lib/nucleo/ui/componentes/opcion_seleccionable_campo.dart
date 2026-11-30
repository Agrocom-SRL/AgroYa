import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Átomo «opción seleccionable»: una casilla de chip o de segmentado de 48 de
/// alto como mínimo. Seleccionada lleva fondo `acentoContenedor`, borde de
/// 1,5 en el acento, texto `sobreAcentoContenedor` y un ícono (el check o el
/// propio de la opción): el estado nunca depende solo del color. Sin
/// seleccionar: superficie, borde de 1 y texto 600.
///
/// La agrupan `GrupoOpcionesCampo` (segmentado o chips) o una pantalla que
/// necesite una sola.
class OpcionSeleccionableCampo extends StatelessWidget {
  const OpcionSeleccionableCampo({
    required this.etiqueta,
    required this.seleccionada,
    required this.onTap,
    this.icono,
    this.expandida = false,
    this.apilada = false,
    super.key,
  });

  final String etiqueta;
  final bool seleccionada;
  final VoidCallback? onTap;

  /// Ícono propio de la opción; seleccionada sin ícono propio muestra un
  /// check. Sin seleccionar, el ícono propio se ve en el tono secundario.
  final IconData? icono;

  /// Centra el contenido en todo el ancho disponible (segmentado).
  final bool expandida;

  /// Pone el ícono sobre la etiqueta: lo pide el segmentado cuando una
  /// opción no entra en una fila (tres opciones en un teléfono chico), para
  /// que la palabra no se parta. Lo decide con [cabeEnFila].
  final bool apilada;

  static const double altoMinimo = ObjetivoTactilCampo.minimo;

  static const double _tamanoIcono = 18;
  static const double _separacionIcono = EspaciadoCampo.s - 2;
  static const double _rellenoHorizontal = EspaciadoCampo.m;

  /// Si ícono y [etiqueta] entran en una fila de [ancho] sin partir la
  /// etiqueta, medida en su peso más ancho (seleccionada).
  static bool cabeEnFila(BuildContext context, String etiqueta, double ancho) {
    final medida = TextPainter(
      text: TextSpan(
        text: etiqueta,
        style: TipografiaCampo.etiquetaCampo.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final necesario =
        _rellenoHorizontal * 2 + _tamanoIcono + _separacionIcono + medida.width;
    medida.dispose();
    return necesario <= ancho;
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final color = seleccionada
        ? paleta.sobreAcentoContenedor
        : paleta.textoSecundario;
    final iconoVisible = seleccionada ? (icono ?? Icons.check_rounded) : icono;
    final forma = BorderRadius.circular(RadioCampo.media);
    return Semantics(
      button: true,
      selected: seleccionada,
      label: etiqueta,
      excludeSemantics: true,
      child: Material(
        color: seleccionada ? paleta.acentoContenedor : paleta.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: forma,
          side: BorderSide(
            color: seleccionada ? paleta.acento : paleta.borde,
            width: seleccionada ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: altoMinimo),
            child: Builder(
              builder: (context) {
                final estilo = TipografiaCampo.etiquetaCampo.copyWith(
                  fontWeight: seleccionada ? FontWeight.w700 : FontWeight.w600,
                  color: seleccionada
                      ? paleta.sobreAcentoContenedor
                      : paleta.texto,
                );
                final texto = Text(
                  etiqueta,
                  textAlign: TextAlign.center,
                  style: estilo,
                );
                final icono = iconoVisible == null
                    ? null
                    : Icon(iconoVisible, size: _tamanoIcono, color: color);
                if (icono != null && apilada) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EspaciadoCampo.s,
                      vertical: EspaciadoCampo.s,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        icono,
                        const SizedBox(height: EspaciadoCampo.xs),
                        texto,
                      ],
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _rellenoHorizontal,
                    vertical: EspaciadoCampo.s,
                  ),
                  child: Row(
                    mainAxisSize: expandida
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icono != null) ...[
                        icono,
                        const SizedBox(width: _separacionIcono),
                      ],
                      Flexible(child: texto),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
