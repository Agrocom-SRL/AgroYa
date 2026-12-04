import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../colores_campo.dart';

/// Fondo de pasto: una base de verde hierba con miles de briznas cortas en
/// varios verdes, dibujado en código (sin imagen, sin marca de agua y sin
/// peso en el APK). Va detrás de los bloques grandes de verde, como la
/// cabecera del perfil. Decorativo y determinista: con la misma [semilla] y
/// el mismo tamaño siempre sale igual, así los goldens no cambian.
class FondoPastoCampo extends StatelessWidget {
  const FondoPastoCampo({this.semilla = 7, this.hijo, super.key});

  final int semilla;
  final Widget? hijo;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: _PintorPasto(semilla),
          child: hijo ?? const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _PintorPasto extends CustomPainter {
  _PintorPasto(this.semilla);

  final int semilla;

  /// Verdes de la hierba de referencia: del más profundo al más vivo.
  static const _verdes = [
    Color(0xFF0F5A12),
    ColoresCampo.verdeHierba,
    Color(0xFF217A26),
    Color(0xFF2E8B2F),
    Color(0xFF3F9A38),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = ColoresCampo.verdeHierba,
    );
    final azar = math.Random(semilla);
    final briznas = (size.width * size.height / 38).clamp(400, 9000).toInt();
    final trazo = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < briznas; i++) {
      final x = azar.nextDouble() * size.width;
      final y = azar.nextDouble() * size.height;
      final largo = 5 + azar.nextDouble() * 9;
      final angulo = -math.pi / 2 + (azar.nextDouble() - 0.5) * 1.1;
      trazo
        ..strokeWidth = 0.8 + azar.nextDouble() * 1.1
        ..color = _verdes[azar.nextInt(_verdes.length)].withValues(
          alpha: 0.35 + azar.nextDouble() * 0.45,
        );
      canvas.drawLine(
        Offset(x, y),
        Offset(x + math.cos(angulo) * largo, y + math.sin(angulo) * largo),
        trazo,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorPasto anterior) => anterior.semilla != semilla;
}
