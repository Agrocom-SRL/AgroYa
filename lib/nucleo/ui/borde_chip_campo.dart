import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Forma de los chips de Material del tema (`ChipThemeData.shape`): un
/// rectángulo redondeado que se pinta [margenVertical] más adentro arriba y
/// abajo de la caja del chip. Así la caja (y el área táctil) mide lo que
/// pide el flavor — 48 en el cliente, 56 en el operador — y lo visible queda
/// compacto, 8 más bajo, como `OpcionSeleccionableCampo`. El fondo, el
/// borde y la onda del toque siguen esta forma; tocar el margen también
/// elige, porque es parte de la caja del chip.
@immutable
class BordeChipCampo extends OutlinedBorder {
  const BordeChipCampo({
    required this.radio,
    this.margenVertical = 0,
    super.side,
  });

  /// Radio de las esquinas de lo visible.
  final double radio;

  /// Lo que lo visible se mete hacia adentro arriba y abajo.
  final double margenVertical;

  RoundedRectangleBorder get _visible => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radio),
    side: side,
  );

  Rect _interior(Rect caja) {
    final margen = margenVertical.clamp(0.0, caja.height / 2);
    return Rect.fromLTRB(
      caja.left,
      caja.top + margen,
      caja.right,
      caja.bottom - margen,
    );
  }

  @override
  EdgeInsetsGeometry get dimensions => _visible.dimensions;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _visible.getInnerPath(_interior(rect), textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _visible.getOuterPath(_interior(rect), textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) =>
      _visible.paint(canvas, _interior(rect), textDirection: textDirection);

  @override
  BordeChipCampo copyWith({BorderSide? side}) => BordeChipCampo(
    radio: radio,
    margenVertical: margenVertical,
    side: side ?? this.side,
  );

  @override
  ShapeBorder scale(double t) => BordeChipCampo(
    radio: radio * t,
    margenVertical: margenVertical * t,
    side: side.scale(t),
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is BordeChipCampo) {
      return BordeChipCampo(
        radio: lerpDouble(a.radio, radio, t)!,
        margenVertical: lerpDouble(a.margenVertical, margenVertical, t)!,
        side: BorderSide.lerp(a.side, side, t),
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is BordeChipCampo) {
      return BordeChipCampo(
        radio: lerpDouble(radio, b.radio, t)!,
        margenVertical: lerpDouble(margenVertical, b.margenVertical, t)!,
        side: BorderSide.lerp(side, b.side, t),
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  bool operator ==(Object other) =>
      other is BordeChipCampo &&
      other.radio == radio &&
      other.margenVertical == margenVertical &&
      other.side == side;

  @override
  int get hashCode => Object.hash(radio, margenVertical, side);
}
