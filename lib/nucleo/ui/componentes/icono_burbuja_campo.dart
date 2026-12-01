import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Ícono de línea en una casilla del contenedor del acento (green-100 en el
/// cliente) con el ícono en `sobreAcentoContenedor`: la misma casilla de
/// [FilaAjusteCampo] (lado 36, radio 12, ícono 20), para que una opción
/// (los canales del código, la explicación de un permiso) se vea como las
/// filas del perfil. Es parte del 30 % verde, nunca ámbar. Con un [tamano]
/// mayor el ícono crece en proporción y el radio se mantiene.
///
/// Decorativo: la fila que lo contiene lleva el texto y la semántica.
class IconoBurbujaCampo extends StatelessWidget {
  const IconoBurbujaCampo(
    this.icono, {
    this.tamano = lado,
    this.peligro = false,
    super.key,
  });

  final IconData icono;
  final double tamano;

  /// Pinta la casilla en `errorContenedor` y el ícono en
  /// `sobreErrorContenedor`: para íconos de borrar.
  final bool peligro;

  /// Lado por defecto: el de la casilla de `FilaAjusteCampo`.
  static const double lado = 36;

  /// Proporción del ícono dentro de la casilla (20 de 36).
  static const double _proporcionIcono = 20 / 36;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return ExcludeSemantics(
      child: Container(
        width: tamano,
        height: tamano,
        decoration: BoxDecoration(
          color: peligro ? paleta.errorContenedor : paleta.acentoContenedor,
          borderRadius: BorderRadius.circular(RadioCampo.chip),
        ),
        child: Icon(
          icono,
          size: tamano * _proporcionIcono,
          color: peligro
              ? paleta.sobreErrorContenedor
              : paleta.sobreAcentoContenedor,
        ),
      ),
    );
  }
}
