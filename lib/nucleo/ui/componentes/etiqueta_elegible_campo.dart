import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Etiqueta elegible (calificaciones y motivos): píldora compacta (36 visibles, texto
/// 13/700) con tilde cuando está elegida (el estado no depende solo del
/// color), dentro de un área táctil de 48.
class EtiquetaElegibleCampo extends StatelessWidget {
  const EtiquetaElegibleCampo({
    required this.texto,
    required this.elegida,
    required this.alElegir,
    super.key,
  });

  final String texto;
  final bool elegida;
  final VoidCallback? alElegir;

  /// Alto visible de la píldora; el toque llega a 48.
  static const double altoVisible = 36;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.capsula);
    final color = elegida ? paleta.sobreAcentoContenedor : paleta.texto;
    return Semantics(
      button: true,
      selected: elegida,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alElegir,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.minimo,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedContainer(
              duration: MovimientoCampo.duracion(
                context,
                MovimientoCampo.rapida,
              ),
              constraints: const BoxConstraints(minHeight: altoVisible),
              decoration: BoxDecoration(
                color: elegida ? paleta.acentoContenedor : paleta.superficie,
                borderRadius: forma,
                border: Border.all(
                  color: elegida ? paleta.acento : paleta.bordeTarjeta,
                  width: elegida ? 1.5 : 1,
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: forma,
                  onTap: alElegir,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EspaciadoCampo.m,
                      vertical: EspaciadoCampo.xs + 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (elegida) ...[
                          Icon(Icons.check_rounded, size: 16, color: color),
                          const SizedBox(width: EspaciadoCampo.xs),
                        ],
                        Flexible(
                          child: Text(
                            texto,
                            style: TipografiaCampo.ayuda.copyWith(
                              color: color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
