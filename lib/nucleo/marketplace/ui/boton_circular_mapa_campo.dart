import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';

/// Átomo «botón flotante circular» de los mapas (como los de Google Maps,
/// con los tokens de AgroYa): «Usar mi ubicación» y «Cambiar capa». Un
/// círculo de 48 en el cliente y 56 en el operador ([visibleDe]; en el modo
/// campo responde en 72 alrededor) en `superficieElevada`, con el borde de
/// tarjeta y la sombra de `ElevacionCampo` nivel 2, y el [icono] de 22.
class BotonCircularMapaCampo extends StatelessWidget {
  const BotonCircularMapaCampo({
    required this.icono,
    required this.tooltip,
    required this.onPressed,
    this.lado = ObjetivoTactilCampo.minimo,
    this.clave,
    this.valor,
    this.anunciarCambios = false,
    super.key,
  });

  /// El ícono (o el indicador de carga) ya coloreado.
  final Widget icono;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Lado del área de toque: 48 en el cliente, 56 o 72 en el operador.
  final double lado;

  /// Va en el botón tocable, para las pruebas.
  final Key? clave;

  /// Estado que el lector de pantalla lee junto al botón (p. ej. la capa
  /// actual o «Buscando tu ubicación»).
  final String? valor;

  /// El lector anuncia cuando [valor] cambia.
  final bool anunciarCambios;

  /// Lado visible del círculo para un área de toque de [lado]: hasta 56
  /// (guantes); más allá crece solo el área invisible alrededor.
  static double visibleDe(double lado) =>
      math.min(lado, ObjetivoTactilCampo.guantes);

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return SizedBox.square(
      dimension: lado,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: visibleDe(lado),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: paleta.superficieElevada,
                shape: BoxShape.circle,
                border: Border.all(color: paleta.bordeTarjeta),
                boxShadow: ElevacionCampo.sombras(paleta, 2),
              ),
            ),
          ),
          // Un solo nodo para el lector: botón, etiqueta y estado.
          MergeSemantics(
            child: Semantics(
              value: valor,
              liveRegion: anunciarCambios,
              child: IconButton(
                key: clave,
                tooltip: tooltip,
                iconSize: ControlFlotanteCampo.icono,
                style: IconButton.styleFrom(
                  fixedSize: Size.square(lado),
                  minimumSize: Size.square(lado),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                ),
                onPressed: onPressed,
                icon: icono,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
