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
    return Semantics(
      label: l10n.componentesPasoDe(actual + 1, pasos.length, pasos[actual]),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < pasos.length; i++) ...[
            if (i > 0) const SizedBox(width: EspaciadoCampo.xs + 2),
            Expanded(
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
                    // El check es un ícono y no el carácter «✓»: Manrope no
                    // trae ese glifo y se veía como un cuadro vacío.
                    Text.rich(
                      TextSpan(
                        children: [
                          if (i < actual)
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 2),
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: paleta.acentoTexto,
                                ),
                              ),
                            ),
                          TextSpan(text: pasos[i]),
                        ],
                      ),
                      style: TipografiaCampo.etiqueta.copyWith(
                        color: i <= actual
                            ? paleta.texto
                            : paleta.textoSecundario,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
