import 'package:flutter/material.dart';

import '../colores_campo.dart';
import '../paleta_campo.dart';

/// Cinco estrellas de solo lectura para un puntaje entero de 1 a 5 (la
/// calificación que dio el cliente, en una tarjeta): las [valor] primeras
/// llenas en el dorado de la estrella y el resto en contorno gris.
///
/// En claro el dorado es el ocre oscuro de la estrella (`estrellaOperador`,
/// 3,6:1 sobre la tarjeta blanca, WCAG 1.4.11); en oscuro, la estrella de la
/// paleta. No lleva texto visible: anuncia [etiqueta] («Calificaste con 5 de
/// 5 estrellas») al lector de pantalla.
class EstrellasPuntajeCampo extends StatelessWidget {
  const EstrellasPuntajeCampo({
    required this.valor,
    required this.etiqueta,
    this.tamano = 18,
    super.key,
  }) : assert(valor >= 0 && valor <= 5);

  final int valor;

  /// Lo que lee el lector de pantalla.
  final String etiqueta;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final claro = Theme.of(context).brightness == Brightness.light;
    final lleno = claro ? ColoresCampo.estrellaOperador : paleta.estrella;
    return Semantics(
      container: true,
      label: etiqueta,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= valor ? Icons.star_rounded : Icons.star_outline_rounded,
              key: ValueKey(
                i <= valor ? 'estrella-llena-$i' : 'estrella-vacia-$i',
              ),
              size: tamano,
              color: i <= valor ? lleno : paleta.textoSecundario,
            ),
        ],
      ),
    );
  }
}
