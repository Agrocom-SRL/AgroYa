import 'package:flutter/material.dart';

import '../tokens_campo.dart';
import 'esqueleto_formas_campo.dart';

/// Esqueleto de burbujas mientras carga la conversación del chat.
class CargaChatCampo extends StatelessWidget {
  const CargaChatCampo({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(EspaciadoCampo.l),
    child: EsqueletoBurbujasChat(),
  );
}
