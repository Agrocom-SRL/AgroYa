import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';
import 'contador_campo.dart';

/// Molécula «botón de ícono con contador»: círculo de 48 en superficie con
/// borde, el ícono en el texto principal y un [ContadorCampo] arriba a la
/// derecha (la campana de notificaciones, con el contador ámbar). El
/// lector de pantalla oye «[etiqueta], [contador]».
class BotonIconoContadorCampo extends StatelessWidget {
  const BotonIconoContadorCampo({
    required this.icono,
    required this.etiqueta,
    required this.onPressed,
    this.contador = 0,
    this.tono = TonoContador.aviso,
    super.key,
  });

  final IconData icono;
  final String etiqueta;
  final VoidCallback? onPressed;
  final int contador;
  final TonoContador tono;

  static const double lado = ObjetivoTactilCampo.minimo;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Semantics(
      button: true,
      label: contador > 0 ? '$etiqueta, $contador' : etiqueta,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: lado,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: paleta.superficie,
              shape: CircleBorder(side: BorderSide(color: paleta.borde)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed,
                child: SizedBox.square(
                  dimension: lado,
                  child: Icon(icono, size: 24, color: paleta.texto),
                ),
              ),
            ),
            if (contador > 0)
              Positioned(
                top: -EspaciadoCampo.xs,
                right: -EspaciadoCampo.xs,
                child: ContadorCampo(
                  key: const ValueKey('boton-icono-contador'),
                  valor: contador,
                  tono: tono,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
