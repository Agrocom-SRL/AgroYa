import 'package:flutter/material.dart';

import '../tokens_campo.dart';
import 'imagen_red_campo.dart';

/// Átomo «foto decorativa»: una foto a todo el ancho, de [alto] y radio 26
/// (el de las tarjetas con foto), que acompaña un estado vacío o encabeza
/// una página con algo del trabajo real (un dron, el mando, el lote). No se
/// anuncia: el texto de al lado dice lo que importa.
class FotoDecorativaCampo extends StatelessWidget {
  const FotoDecorativaCampo({
    required this.foto,
    this.alto = altoPredeterminado,
    super.key,
  });

  /// `assets/…` o URL.
  final String foto;
  final double alto;

  static const double altoPredeterminado = 160;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(RadioCampo.tarjetaFoto),
        child: SizedBox(
          height: alto,
          width: double.infinity,
          child: ImagenRedCampo(referencia: foto),
        ),
      ),
    );
  }
}
