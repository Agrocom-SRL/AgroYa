import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Átomo «ícono ámbar»: la acción de crear de una página, en la cabecera
/// (el «+» de Mis drones). Círculo ámbar con el ícono en grafito
/// (`sobreAmbar`), de 44 dp visibles y 56 dp de objetivo táctil (guantes).
/// Va en la cabecera y no como botón flotante: la lista conserva todo su
/// alto. [tooltip] es también lo que anuncia el lector de pantalla.
class BotonIconoAmbarCampo extends StatelessWidget {
  const BotonIconoAmbarCampo({
    required this.onPressed,
    required this.tooltip,
    this.icono = Icons.add_rounded,
    super.key,
  });

  final VoidCallback? onPressed;
  final String tooltip;
  final IconData icono;

  /// Diámetro del círculo visible.
  static const double diametro = 44;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(ObjetivoTactilCampo.guantes),
        fixedSize: const Size.square(ObjetivoTactilCampo.guantes),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      icon: Container(
        width: diametro,
        height: diametro,
        decoration: BoxDecoration(color: paleta.ambar, shape: BoxShape.circle),
        child: Icon(icono, color: paleta.sobreAmbar, size: 28),
      ),
    );
  }
}
