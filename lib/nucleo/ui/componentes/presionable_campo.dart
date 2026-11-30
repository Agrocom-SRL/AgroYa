import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Átomo «superficie presionable»: una tarjeta o fila tocable que se encoge
/// a `MovimientoCampo.escalaPresionado` (0,97) mientras se presiona, en
/// `MovimientoCampo.presion` (120 ms) con la curva de entrada (ease-out), y
/// vuelve al soltar. Confirma que la app oyó el toque.
///
/// Pinta el fondo ([color], por defecto la superficie), la [forma] y el
/// [borde], y lleva el ripple de Material. La escala sigue al resaltado de
/// `InkWell`: si el dedo empieza a desplazar una lista, el toque se cancela
/// y la tarjeta vuelve a su tamaño. Con «reducir movimiento» no escala (el
/// ripple sigue como respuesta). Sin [onTap] no reacciona.
///
/// No pone semántica: quien lo usa declara el botón y su etiqueta.
class PresionableCampo extends StatefulWidget {
  const PresionableCampo({
    required this.child,
    required this.onTap,
    this.color,
    this.forma = const BorderRadius.all(
      Radius.circular(RadioCampo.tarjetaCompacta),
    ),
    this.borde = BorderSide.none,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Fondo; nulo = `paleta.superficie`.
  final Color? color;
  final BorderRadius forma;
  final BorderSide borde;

  @override
  State<PresionableCampo> createState() => _PresionableCampoState();
}

class _PresionableCampoState extends State<PresionableCampo> {
  bool _presionado = false;

  void _resaltar(bool valor) {
    if (_presionado != valor) setState(() => _presionado = valor);
  }

  @override
  Widget build(BuildContext context) {
    final escala =
        _presionado &&
            widget.onTap != null &&
            !MovimientoCampo.reducido(context)
        ? MovimientoCampo.escalaPresionado
        : 1.0;
    return AnimatedScale(
      scale: escala,
      duration: MovimientoCampo.presion,
      curve: MovimientoCampo.entrada,
      child: Material(
        color: widget.color ?? context.paleta.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: widget.forma,
          side: widget.borde,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: _resaltar,
          child: widget.child,
        ),
      ),
    );
  }
}
