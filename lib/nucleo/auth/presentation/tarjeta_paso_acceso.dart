import 'package:flutter/material.dart';

import '../../ui/componentes/encabezado_de_marca.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';

/// Cuánto se monta la tarjeta del paso sobre el borde inferior de la foto.
const double solapeTarjetaPasoAcceso = EspaciadoCampo.xxl;

/// Tarjeta de un paso del acceso por celular (nombre, celular y código):
/// superficie con el borde de tarjeta y la sombra sutil, que se monta sobre la
/// cabecera con foto de `PaginaAcceso`. Lleva el título, la ayuda, los campos
/// y la acción principal del paso.
class TarjetaPasoAcceso extends StatelessWidget {
  const TarjetaPasoAcceso({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Container(
      key: const Key('tarjeta-paso-acceso'),
      padding: const EdgeInsets.all(EspaciadoCampo.xl),
      decoration: BoxDecoration(
        color: paleta.superficie,
        borderRadius: BorderRadius.circular(RadioCampo.cuadro),
        border: Border.all(color: paleta.bordeTarjeta),
        boxShadow: ElevacionCampo.sombras(paleta, 1),
      ),
      child: child,
    );
  }
}

/// Desplazable de un paso con su tarjeta: el margen de la página a los lados,
/// sin espacio arriba (la tarjeta arranca sobre la foto) y el teclado se
/// esconde al arrastrar.
///
/// Al enfocar un campo, Flutter lo trae a la vista con una animación; mientras
/// un desplazable anima ignora los toques, así que el botón del paso no
/// respondía justo después de escribir. Aquí ese ajuste es un salto directo
/// ([_ControlSinAnimar]): el botón responde siempre (ADR 0047).
class DesplazableTarjetaAcceso extends StatefulWidget {
  const DesplazableTarjetaAcceso({required this.child, super.key});

  final Widget child;

  @override
  State<DesplazableTarjetaAcceso> createState() =>
      _DesplazableTarjetaAccesoState();
}

class _DesplazableTarjetaAccesoState extends State<DesplazableTarjetaAcceso> {
  final _control = _ControlSinAnimar();

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    return SingleChildScrollView(
      controller: _control,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(margen, 0, margen, EspaciadoCampo.xl),
      child: TarjetaPasoAcceso(child: widget.child),
    );
  }
}

/// Controlador cuyo desplazamiento programado (traer un campo a la vista) es
/// un salto, no una animación que bloquee los toques. El arrastre del dedo no
/// cambia.
class _ControlSinAnimar extends ScrollController {
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _PosicionSinAnimar(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _PosicionSinAnimar extends ScrollPositionWithSingleContext {
  _PosicionSinAnimar({
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  @override
  Future<void> animateTo(
    double to, {
    required Duration duration,
    required Curve curve,
  }) {
    jumpTo(to.clamp(minScrollExtent, maxScrollExtent));
    return Future<void>.value();
  }
}

/// Cabecera con foto de los pasos del acceso: la foto del flavor, un
/// degradado del verde de la cabecera del tema que asegura el contraste del
/// texto (≥ 85 % de opacidad bajo la marca) y la marca en su variante para
/// fondo oscuro. Con [plegada] (teclado abierto o texto muy ampliado) solo
/// queda la flecha; el alto lo anima `PaginaAcceso` sin cambiar el árbol.
class CabeceraFotoAcceso extends StatelessWidget {
  const CabeceraFotoAcceso({
    required this.foto,
    required this.rol,
    required this.plegada,
    required this.conVolver,
    super.key,
  });

  /// Ruta de la foto en `assets/imagenes/`, la que elige cada app.
  final String foto;
  final RolApp rol;
  final bool plegada;
  final bool conVolver;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final media = MediaQuery.of(context);
    final margen = EspaciadoCampo.margenLateral(media.size.width);
    final duracion = MovimientoCampo.duracion(context, MovimientoCampo.rapida);
    final verde = paleta.cabecera;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: Image.asset(
            foto,
            fit: BoxFit.cover,
            cacheWidth: 900,
            alignment: Alignment.center,
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                verde.withValues(alpha: 0.55),
                verde.withValues(alpha: 0.85),
                verde.withValues(alpha: 0.92),
              ],
              stops: const [0, 0.4, 1],
            ),
          ),
        ),
        Positioned(
          left: margen,
          right: margen,
          bottom: solapeTarjetaPasoAcceso + EspaciadoCampo.l,
          child: AnimatedOpacity(
            duration: duracion,
            opacity: plegada ? 0 : 1,
            child: IgnorePointer(
              ignoring: plegada,
              child: ExcludeSemantics(
                excluding: plegada,
                child: EncabezadoDeMarca(
                  rol: rol,
                  compacto: true,
                  sobreFoto: true,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: media.padding.top,
          left: margen - EspaciadoCampo.m,
          child: conVolver
              ? IconButton(
                  key: const Key('acceso-volver'),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  color: paleta.sobreCabecera,
                  constraints: const BoxConstraints.tightFor(
                    width: ObjetivoTactilCampo.guantes,
                    height: ObjetivoTactilCampo.guantes,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  /// Alto de la cabecera abierta: ~28 % de la pantalla, entre 176 y 240,
  /// más la barra de estado.
  static double altoAbierta(MediaQueryData media) =>
      (media.size.height * 0.28).clamp(176.0, 240.0) + media.padding.top;

  /// Alto plegada: la fila de la flecha y el solape de la tarjeta.
  static double altoPlegada(MediaQueryData media) =>
      media.padding.top +
      ObjetivoTactilCampo.guantes +
      solapeTarjetaPasoAcceso +
      EspaciadoCampo.xs;
}
