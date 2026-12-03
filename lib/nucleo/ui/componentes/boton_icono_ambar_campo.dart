import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Átomo «botón de ícono ámbar»: círculo de 48 en ámbar con el ícono en
/// `sobreAmbar`, la acción de agregar de la cabecera de una página
/// (`PaginaPerfilCampo.acciones`). El ámbar es el 10 % de la atención: va en
/// la única acción de la pantalla, nunca en un bloque grande. El lector de
/// pantalla oye [etiqueta] como botón. [lado] es 48 por defecto; en la app
/// del operador (guantes) se pasa `ObjetivoTactilCampo.guantes`, 56.
class BotonIconoAmbarCampo extends StatelessWidget {
  const BotonIconoAmbarCampo({
    required this.icono,
    required this.etiqueta,
    required this.onPressed,
    this.lado = ObjetivoTactilCampo.minimo,
    super.key,
  });

  final IconData icono;
  final String etiqueta;
  final VoidCallback? onPressed;

  /// Diámetro del círculo, que es también su objetivo táctil.
  final double lado;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: etiqueta,
      excludeSemantics: true,
      child: Tooltip(
        message: etiqueta,
        child: SizedBox.square(
          dimension: lado,
          child: Material(
            color: paleta.ambar,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Icon(icono, size: 24, color: paleta.sobreAmbar),
            ),
          ),
        ),
      ),
    );
  }
}
