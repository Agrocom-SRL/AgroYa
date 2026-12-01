import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../tokens_campo.dart';

/// Contenido de un botón que envía información: mantiene el ancho y el alto
/// del botón en reposo (el contenido normal sigue ocupando su lugar, solo se
/// oculta) y encima muestra un indicador circular pequeño del color del
/// texto más el verbo en gerundio («Enviando…», «Guardando…»).
///
/// El cambio dura `MovimientoCampo.rapida` y es instantáneo con movimiento
/// reducido. El gerundio se encoge si no cabe; nunca cambia el tamaño del
/// botón.
class ContenidoEnvioCampo extends StatelessWidget {
  const ContenidoEnvioCampo({
    required this.enviando,
    required this.textoEnviando,
    required this.color,
    required this.child,
    super.key,
  });

  final bool enviando;

  /// Gerundio visible mientras envía. Nulo = «Enviando…».
  final String? textoEnviando;

  /// Color del texto del botón: lo toman el indicador y el gerundio.
  final Color color;
  final Widget child;

  /// «Enviando…» localizado.
  static String gerundioPorDefecto(BuildContext context) =>
      AppLocalizations.of(context).componentesEnviando;

  @override
  Widget build(BuildContext context) {
    final duracion = MovimientoCampo.duracion(context, MovimientoCampo.rapida);
    final gerundio = textoEnviando ?? gerundioPorDefecto(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedOpacity(
          opacity: enviando ? 0 : 1,
          duration: duracion,
          curve: MovimientoCampo.entrada,
          child: child,
        ),
        if (enviando)
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: duracion,
              curve: MovimientoCampo.entrada,
              builder: (_, valor, hijo) => Opacity(opacity: valor, child: hijo),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: EspaciadoCampo.s),
                      Text(
                        gerundio,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Envuelve el botón con la semántica de un envío en curso: anuncia el
/// gerundio como región viva y oculta el árbol visual (indicador incluido).
/// Fuera del envío no altera la semántica del botón.
Widget semanticaDeEnvio(
  BuildContext context, {
  required bool enviando,
  required String? textoEnviando,
  required Widget child,
}) {
  return Semantics(
    button: enviando ? true : null,
    enabled: enviando ? false : null,
    liveRegion: enviando,
    label: enviando
        ? (textoEnviando ?? ContenidoEnvioCampo.gerundioPorDefecto(context))
        : null,
    excludeSemantics: enviando,
    child: child,
  );
}
