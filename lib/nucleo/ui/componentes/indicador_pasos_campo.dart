import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Molécula «indicador de pasos» de un flujo corto (Publicar solicitud: 4
/// pasos). Una columna por paso, separadas por 6: barra de 6 de alto (acento
/// en los hechos y el actual, borde en los pendientes) y la etiqueta 12/700
/// debajo; los hechos llevan un ícono de check delante, así el avance no
/// depende solo del color. El lector de pantalla anuncia «Paso N de M: etiqueta».
///
/// Con [soloBarras] no dibuja las etiquetas: para el texto muy ampliado,
/// cuando la pantalla nombra el paso en curso en otro lugar.
class IndicadorPasosCampo extends StatelessWidget {
  const IndicadorPasosCampo({
    required this.pasos,
    required this.actual,
    this.soloBarras = false,
    super.key,
  });

  /// Etiquetas de los pasos, en orden.
  final List<String> pasos;

  /// Índice (desde 0) del paso en curso; debe estar dentro de [pasos].
  final int actual;

  /// Sin etiquetas bajo las barras.
  final bool soloBarras;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final estiloBase = TipografiaCampo.etiqueta;
    return Semantics(
      container: true,
      label: l10n.componentesPasoDe(actual + 1, pasos.length, pasos[actual]),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < pasos.length; i++) ...[
            if (i > 0) const SizedBox(width: EspaciadoCampo.xs + 2),
            Expanded(
              child: Semantics(
                container: true,
                excludeSemantics: true,
                label: i < actual
                    ? l10n.componentesPasoCompletado(pasos[i])
                    : pasos[i],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= actual ? paleta.acento : paleta.borde,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    if (!soloBarras) ...[
                      const SizedBox(height: EspaciadoCampo.xs + 2),
                      _Rotulo(
                        texto: pasos[i],
                        conCheck: i < actual,
                        estilo: estiloBase.copyWith(
                          color: i <= actual
                              ? paleta.texto
                              : paleta.textoSecundario,
                        ),
                        colorCheck: paleta.acentoTexto,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Rótulo de un paso: siempre una sola línea, alineada a la misma base. La
/// marca de «hecho» va delante solo si cabe entera junto al texto; si no, se
/// omite (la barra llena y la etiqueta semántica ya lo dicen). Si ni el texto
/// cabe, se corta con elipsis.
class _Rotulo extends StatelessWidget {
  const _Rotulo({
    required this.texto,
    required this.conCheck,
    required this.estilo,
    required this.colorCheck,
  });

  final String texto;
  final bool conCheck;
  final TextStyle estilo;
  final Color colorCheck;

  static const double _lado = 14;
  static const double _separacion = 2;

  @override
  Widget build(BuildContext context) {
    final escala = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        var conMarca = conCheck;
        if (conMarca) {
          final medida = TextPainter(
            text: TextSpan(text: texto, style: estilo),
            textDirection: Directionality.of(context),
            textScaler: escala,
            maxLines: 1,
          )..layout();
          conMarca = medida.width + _lado + _separacion <= c.maxWidth;
          medida.dispose();
        }
        final rotulo = Text(
          texto,
          style: estilo,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        );
        if (!conMarca) return rotulo;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(Icons.check_rounded, size: _lado, color: colorCheck),
            const SizedBox(width: _separacion),
            Expanded(child: rotulo),
          ],
        );
      },
    );
  }
}
