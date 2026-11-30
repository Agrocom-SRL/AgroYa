import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Molécula «indicador de rondas»: la única indicación de ronda y turno de
/// una negociación. Arriba, [titulo] («Ronda 2 de 5», 17/800) y, si le toca
/// responder a quien mira, la pastilla [etiquetaTurno] («Tu turno») en
/// ámbar tenue con el rayo; debajo, [total] segmentos a ancho completo:
/// hechos en el acento, el del turno en ámbar y los pendientes en green-100.
/// [nota] es una línea breve opcional bajo la barra («Es la ronda final…»).
///
/// No decide nada: la ronda y el turno llegan del servidor (o del estado
/// que los lee). El lector de pantalla lo anuncia como un solo bloque con
/// [semantica].
class IndicadorRondasCampo extends StatelessWidget {
  const IndicadorRondasCampo({
    required this.titulo,
    required this.ronda,
    required this.total,
    required this.semantica,
    this.etiquetaTurno,
    this.nota,
    super.key,
  });

  final String titulo;

  /// Ronda en curso, desde 1.
  final int ronda;

  /// Cantidad de segmentos de la barra.
  final int total;

  /// Lo que lee el lector de pantalla en vez del bloque.
  final String semantica;

  /// Con texto, es el turno de quien mira: pastilla ámbar y el segmento de
  /// la ronda en ámbar.
  final String? etiquetaTurno;

  /// Aclaración breve bajo la barra.
  final String? nota;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final esTurno = etiquetaTurno != null;
    return Semantics(
      container: true,
      liveRegion: true,
      label: [semantica, ?nota].join('. '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: EspaciadoCampo.m,
            runSpacing: EspaciadoCampo.s,
            children: [
              Text(
                titulo,
                style: TipografiaCampo.tituloSeccion.copyWith(
                  color: paleta.texto,
                ),
              ),
              if (esTurno)
                DecoratedBox(
                  key: const ValueKey('indicador-rondas-turno'),
                  decoration: BoxDecoration(
                    color: paleta.ambarContenedor,
                    borderRadius: BorderRadius.circular(RadioCampo.capsula),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EspaciadoCampo.m,
                      vertical: EspaciadoCampo.xs + 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          size: 18,
                          color: paleta.sobreAmbarContenedor,
                        ),
                        const SizedBox(width: EspaciadoCampo.xs),
                        Text(
                          etiquetaTurno!,
                          style: TipografiaCampo.etiquetaCampo.copyWith(
                            color: paleta.sobreAmbarContenedor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.m),
          Row(
            children: [
              for (var i = 1; i <= total; i++) ...[
                if (i > 1) const SizedBox(width: EspaciadoCampo.xs),
                Expanded(
                  child: Container(
                    height: EspaciadoCampo.s,
                    decoration: BoxDecoration(
                      color: i < ronda
                          ? paleta.acento
                          : (i == ronda && esTurno
                                ? paleta.ambar
                                : paleta.acentoContenedor),
                      borderRadius: BorderRadius.circular(RadioCampo.capsula),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (nota != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              nota!,
              style: TipografiaCampo.ayuda.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
