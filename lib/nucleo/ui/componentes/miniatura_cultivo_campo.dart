import 'package:flutter/material.dart';

import '../imagenes_campo.dart';
import '../paleta_campo.dart';
import '../tokens_campo.dart';
import 'icono_agrocom.dart';
import 'imagen_red_campo.dart';

/// Átomo «miniatura de cultivo»: un cuadrado de [lado] con radio 12 que
/// muestra la foto propia del [cultivo] (soya, maíz, trigo) o, si no tiene,
/// el ícono `cultivo` en el acento sobre `acentoContenedor` (green-100), así
/// una lista de cultivos no repite la misma foto genérica. Decorativa: el
/// nombre del cultivo va siempre en texto al lado.
class MiniaturaCultivoCampo extends StatelessWidget {
  const MiniaturaCultivoCampo({
    required this.cultivo,
    this.lado = 40,
    super.key,
  });

  final String cultivo;
  final double lado;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final foto = ImagenesCampo.fotoPropiaDeCultivo(cultivo);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(RadioCampo.chip),
        child: SizedBox.square(
          dimension: lado,
          child: foto != null
              ? ImagenRedCampo(referencia: foto, ancho: lado, alto: lado)
              : ColoredBox(
                  key: const ValueKey('miniatura-cultivo-icono'),
                  color: paleta.acentoContenedor,
                  child: Center(
                    child: IconoAgrocom(
                      IconoAgrocomId.cultivo,
                      tamano: lado * 0.6,
                      color: paleta.sobreAcentoContenedor,
                      excluirSemantica: true,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
