import 'package:flutter/material.dart';

import '../colores_campo.dart';
import '../paleta_campo.dart';
import '../sobre_foto_campo.dart';
import '../tokens_campo.dart';

/// Armazón de las pantallas de acceso con ondas: una zona superior naranja de
/// marca con dos ondas superpuestas (la trasera en naranja pleno y la
/// delantera en naranja aclarado), el cuerpo sobre la superficie y una onda
/// inferior de naranja pleno donde vive la acción. Es el mismo en las dos
/// apps; solo cambia lo que se le pasa.
///
/// - [cabecera]: va sobre la onda superior (la marca).
/// - [cuerpo]: se desplaza sobre la superficie; trae su propio contenido, el
///   armazón le pone el margen de página y el espacio inferior.
/// - [pie]: va sobre la onda inferior (enlace secundario y acción).
///
/// Con el teclado abierto o con el texto muy ampliado, la zona superior se
/// reduce a una franja y la onda inferior se vuelve una banda plana, para que
/// el formulario y la acción quepan. Respeta las áreas seguras.
class ArmazonOndasCampo extends StatelessWidget {
  const ArmazonOndasCampo({
    required this.cabecera,
    required this.cuerpo,
    this.pie,
    super.key,
  });

  final Widget cabecera;
  final Widget cuerpo;
  final Widget? pie;

  /// Ancho máximo del contenido; en tableta se centra con él.
  static const double anchoContenido = 440;

  /// Tope del alto de la zona superior (sin el área segura).
  static const double altoMaximoSuperior = 220;

  /// Alto de la onda inferior sin el área segura.
  static const double altoInferior = 96;

  /// Naranja pleno de la marca.
  static const Color naranja = ColoresCampo.naranjaMarca;

  /// Tinta sobre el naranja: la que pasa 4,5:1 (el blanco no llega).
  static const Color tinta = ColoresCampo.grafitoCliente;

  /// Naranja aclarado de la onda delantera (~35 % hacia blanco).
  static Color get naranjaClaro =>
      Color.lerp(naranja, SobreFotoCampo.texto, 0.35)!;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final media = MediaQuery.of(context);
    final margen = EspaciadoCampo.xl;
    final teclado = media.viewInsets.bottom > 0;
    final ampliado = media.textScaler.scale(10) > 13;
    final franja = teclado || ampliado;
    final alto = media.size.height;
    final fraccion = alto <= 640 ? 0.18 : 0.26;
    final altoOndas = franja
        ? ObjetivoTactilCampo.minimo + EspaciadoCampo.xl
        : (alto * fraccion).clamp(0.0, altoMaximoSuperior);
    final contenido = BoxConstraints(maxWidth: anchoContenido + 2 * margen);
    return Scaffold(
      backgroundColor: paleta.superficie,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomPaint(
            painter: _OndasSuperiores(naranja, naranjaClaro),
            child: Padding(
              padding: EdgeInsets.only(top: media.padding.top),
              child: SizedBox(
                height: altoOndas,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: contenido,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        margen,
                        EspaciadoCampo.m,
                        margen,
                        0,
                      ),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: cabecera,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: contenido,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    margen,
                    EspaciadoCampo.l,
                    margen,
                    EspaciadoCampo.xl,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: cuerpo,
                ),
              ),
            ),
          ),
          if (pie != null)
            CustomPaint(
              painter: _OndaInferior(naranja, plana: teclado),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: teclado ? 0 : altoInferior + media.padding.bottom,
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: ConstrainedBox(
                    constraints: contenido,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        margen,
                        teclado ? EspaciadoCampo.s : EspaciadoCampo.xl,
                        margen,
                        (teclado ? 0 : media.padding.bottom) + EspaciadoCampo.m,
                      ),
                      child: pie,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OndasSuperiores extends CustomPainter {
  const _OndasSuperiores(this.pleno, this.claro);

  final Color pleno;
  final Color claro;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final trasera = Path()
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.80)
      ..cubicTo(w * 0.78, h * 1.02, w * 0.56, h * 0.62, w * 0.32, h * 0.86)
      ..cubicTo(w * 0.18, h * 1.0, w * 0.06, h * 0.92, 0, h * 0.84)
      ..close();
    final delantera = Path()
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.38)
      ..cubicTo(w * 0.80, h * 0.78, w * 0.52, h * 0.30, w * 0.28, h * 0.56)
      ..cubicTo(w * 0.14, h * 0.72, w * 0.05, h * 0.66, 0, h * 0.58)
      ..close();
    canvas
      ..drawPath(trasera, Paint()..color = pleno)
      ..drawPath(delantera, Paint()..color = claro);
  }

  @override
  bool shouldRepaint(_OndasSuperiores anterior) =>
      anterior.pleno != pleno || anterior.claro != claro;
}

class _OndaInferior extends CustomPainter {
  const _OndaInferior(this.color, {required this.plana});

  final Color color;
  final bool plana;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    if (plana) {
      path.addRect(Offset.zero & size);
    } else {
      final cresta = (h * 0.30).clamp(0.0, 28.0);
      path
        ..moveTo(0, h)
        ..lineTo(0, cresta * 1.2)
        ..cubicTo(
          w * 0.22,
          -cresta * 0.3,
          w * 0.42,
          cresta * 1.6,
          w * 0.64,
          cresta * 0.7,
        )
        ..cubicTo(w * 0.82, 0, w * 0.93, cresta * 0.3, w, cresta * 0.6)
        ..lineTo(w, h)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_OndaInferior anterior) =>
      anterior.color != color || anterior.plana != plana;
}
