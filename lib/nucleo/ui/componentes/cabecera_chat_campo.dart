import 'package:flutter/material.dart';

import '../tokens_campo.dart';
import 'cabecera_verde_campo.dart';

/// Cabecera del chat, la misma en las dos apps: una fila (volver, nombre
/// con elipsis, acción) y, debajo, una línea corta con el trabajo («lote ·
/// estado»). La escala de texto de la banda se limita a [escalaMaxima] para
/// que a 200 % la conversación conserve el alto; el resto de la pantalla
/// escala completo. El color y el objetivo táctil salen del tema de cada app.
class CabeceraChatCampo extends StatelessWidget {
  const CabeceraChatCampo({
    required this.titulo,
    this.detalle,
    this.alVolver,
    this.etiquetaVolver,
    this.ladoVolver,
    this.acciones = const [],
    super.key,
  });

  /// La otra parte (el operador o el cliente).
  final String titulo;

  /// El trabajo al que pertenece el chat: «lote · estado».
  final String? detalle;

  final VoidCallback? alVolver;
  final String? etiquetaVolver;

  /// Lado táctil de volver; sin valor, el de [CabeceraVerdeCampo].
  final double? ladoVolver;
  final List<Widget> acciones;

  /// Escala de texto máxima de la banda.
  static const double escalaMaxima = 1.3;

  @override
  Widget build(BuildContext context) {
    final navegador = Navigator.of(context);
    final volver =
        alVolver ?? (navegador.canPop() ? () => navegador.maybePop() : null);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: escalaMaxima,
      child: CabeceraVerdeCampo(
        key: const ValueKey('chat-cabecera'),
        titulo: titulo,
        subtitulo: detalle,
        alVolver: volver,
        etiquetaVolver: etiquetaVolver,
        ladoVolver: ladoVolver ?? ObjetivoTactilCampo.minimo,
        acciones: acciones,
        conPasto: true,
        compacta: true,
      ),
    );
  }
}
