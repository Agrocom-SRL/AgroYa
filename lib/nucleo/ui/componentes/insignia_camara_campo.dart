import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// La insignia de cámara del borde inferior derecho de un avatar propio: en la
/// cabecera de Perfil y, sin foto, en el saludo de la primera pestaña. Va en
/// el verde de marca (la foto es opcional, no una «acción requerida»). Es solo
/// un dibujo: el toque y la etiqueta son del avatar.
class InsigniaCamaraCampo extends StatelessWidget {
  const InsigniaCamaraCampo({this.compacta = false, super.key});

  /// Para el avatar de 48 del saludo: no tapa la inicial ni el dibujo.
  final bool compacta;

  /// Cuánto sobresale del borde del avatar.
  static const double desborde = 2;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Container(
      padding: const EdgeInsets.all(EspaciadoCampo.xs),
      decoration: BoxDecoration(
        color: paleta.superficie,
        shape: BoxShape.circle,
        border: Border.all(color: paleta.bordeFuerte),
      ),
      child: Icon(
        Icons.photo_camera_outlined,
        size: compacta ? 12 : 16,
        color: paleta.acentoTexto,
      ),
    );
  }
}
