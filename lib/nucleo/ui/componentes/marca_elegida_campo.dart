import 'package:flutter/material.dart';

import '../paleta_campo.dart';

/// Átomo «marca de lo elegido»: un disco relleno de `ambar` con el ícono en
/// `sobreAmbar` (por defecto el check). Es el 10 % de ámbar de una
/// selección: la opción elegida conserva su fondo green-100 y su borde en
/// el acento (el 30 % verde) y lleva esta marca donde antes iba un check
/// verde. El ícono sobre el disco es AA o más en los tres temas (7,6:1 en
/// los claros, 13,3:1 en el oscuro); nunca hay texto ámbar sobre blanco.
///
/// Decorativa para el lector de pantalla: el estado lo anuncia el control
/// que la contiene (`selected`).
class MarcaElegidaCampo extends StatelessWidget {
  const MarcaElegidaCampo({
    this.icono = Icons.check_rounded,
    this.lado = ladoPorDefecto,
    super.key,
  });

  final IconData icono;

  /// Diámetro del disco; el ícono ocupa el 70 %.
  final double lado;

  static const double ladoPorDefecto = 22;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return ExcludeSemantics(
      child: Container(
        width: lado,
        height: lado,
        decoration: BoxDecoration(color: paleta.ambar, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Icon(icono, size: lado * 0.7, color: paleta.sobreAmbar),
      ),
    );
  }
}
