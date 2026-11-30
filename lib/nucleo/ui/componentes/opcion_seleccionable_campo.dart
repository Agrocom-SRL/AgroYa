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

  static const double altoMinimo = ObjetivoTactilCampo.minimo;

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
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.m,
                vertical: EspaciadoCampo.s,
              ),
              child: Row(
                mainAxisSize: expandida ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (iconoVisible != null) ...[
                    Icon(iconoVisible, size: 18, color: color),
                    const SizedBox(width: EspaciadoCampo.s - 2),
                  ],
                  Flexible(
                    child: Text(
                      etiqueta,
                      textAlign: TextAlign.center,
                      style: TipografiaCampo.etiquetaCampo.copyWith(
                        fontWeight: seleccionada
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: seleccionada
                            ? paleta.sobreAcentoContenedor
                            : paleta.texto,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
