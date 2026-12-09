import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Armazón de las pantallas con cabecera plana (flecha atrás + título sobre
/// el fondo): la [cabecera] queda fija y el [cuerpo] desplazable se recorta en
/// una línea limpia justo debajo de ella. Un separador de 1 px con el color de
/// borde aparece solo cuando el cuerpo está desplazado (fundido de 180 ms; sin
/// animación si el sistema pide reducir movimiento), así nunca asoma una línea
/// de texto cortada pegada al título.
///
/// El cuerpo debe traer su propio espacio superior estándar (padding del
/// scroll). Escucha el desplazamiento del cuerpo por notificaciones: no
/// necesita un controlador.
class ArmazonCabeceraPlanaCampo extends StatefulWidget {
  const ArmazonCabeceraPlanaCampo({
    required this.cabecera,
    required this.cuerpo,
    super.key,
  });

  final Widget cabecera;

  /// Parte que se desplaza; ocupa el resto del alto.
  final Widget cuerpo;

  @override
  State<ArmazonCabeceraPlanaCampo> createState() =>
      _ArmazonCabeceraPlanaCampoState();
}

class _ArmazonCabeceraPlanaCampoState extends State<ArmazonCabeceraPlanaCampo> {
  bool _desplazado = false;

  bool _alDesplazar(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final desplazado = n.metrics.pixels > 0.5;
    if (desplazado != _desplazado) setState(() => _desplazado = desplazado);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final duracion = MovimientoCampo.duracion(
      context,
      const Duration(milliseconds: 180),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.cabecera,
        AnimatedContainer(
          key: const ValueKey('separador-cabecera-plana'),
          duration: duracion,
          height: 1,
          color: _desplazado ? paleta.borde : paleta.borde.withAlpha(0),
        ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _alDesplazar,
            child: ClipRect(child: widget.cuerpo),
          ),
        ),
      ],
    );
  }
}

/// Degradado corto del color de fondo sobre el borde superior de un
/// desplazable que arranca bajo una cabecera de borde curvo (la verde): al
/// desplazar, el contenido se funde con el fondo y no queda medio renglón
/// «colgado» contra la curva. No intercepta toques.
class VeloSuperiorDesplazableCampo extends StatelessWidget {
  const VeloSuperiorDesplazableCampo({required this.child, super.key});

  final Widget child;

  /// Alto del degradado; menor que el espacio superior estándar del scroll,
  /// así en reposo no tapa nada.
  static const double alto = 16;

  @override
  Widget build(BuildContext context) {
    final fondo = context.paleta.fondo;
    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: alto,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [fondo, fondo.withAlpha(0)],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
