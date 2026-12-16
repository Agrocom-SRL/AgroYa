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
class DesplazableTarjetaAcceso extends StatelessWidget {
  const DesplazableTarjetaAcceso({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(margen, 0, margen, EspaciadoCampo.xl),
      child: TarjetaPasoAcceso(child: child),
    );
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
