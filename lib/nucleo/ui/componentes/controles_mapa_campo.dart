import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Átomo «superficie flotante»: el fondo de un control sobre un mapa a
/// sangre, como en Apple Maps. Superficie elevada translúcida (clara en
/// claro, oscura en oscuro) con el mapa desenfocado detrás, un filo de
/// 0,5 en el borde y la sombra suave de `ElevacionCampo` (sin sombra en el
/// modo campo, que se apoya en el borde y casi no transparenta).
class SuperficieFlotanteCampo extends StatelessWidget {
  const SuperficieFlotanteCampo({
    required this.child,
    this.forma = const StadiumBorder(),
    super.key,
  });

  final Widget child;

  /// Forma de la superficie: círculo, cápsula o rectángulo redondeado.
  final OutlinedBorder forma;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final opacidad = paleta.esCampo
        ? ControlFlotanteCampo.opacidadCampo
        : ControlFlotanteCampo.opacidad;
    final conBorde = forma.copyWith(
      side: BorderSide(color: paleta.borde, width: paleta.esCampo ? 1 : 0.5),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: forma,
        shadows: ElevacionCampo.sombras(paleta, 2),
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: forma),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: ControlFlotanteCampo.desenfoque,
            sigmaY: ControlFlotanteCampo.desenfoque,
          ),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: paleta.superficieElevada.withValues(alpha: opacidad),
              shape: conBorde,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Lo que hace un botón sobre el mapa: ícono, etiqueta (tooltip y lector de
/// pantalla) y acción. Sin [onPressed] queda apagado (el zoom en su límite).
/// La [clave] va en el botón tocable, para las pruebas.
class AccionMapaCampo {
  const AccionMapaCampo({
    required this.icono,
    required this.tooltip,
    required this.onPressed,
    this.clave,
  });

  final IconData icono;
  final String tooltip;
  final VoidCallback? onPressed;
  final Key? clave;
}

/// Átomo «botón sobre el mapa»: se ve como un círculo translúcido de 44
/// ([ControlFlotanteCampo.visible]) con el ícono de 22 en el color del
/// texto, pero ocupa y responde en [areaToque] (48 en el cliente, 56 o 72
/// en el operador): el área invisible alrededor del círculo cumple el
/// objetivo táctil sin agrandar el botón.
class BotonMapaCampo extends StatelessWidget {
  const BotonMapaCampo({
    required this.accion,
    this.areaToque = ObjetivoTactilCampo.minimo,
    super.key,
  });

  final AccionMapaCampo accion;
  final double areaToque;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: areaToque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const ExcludeSemantics(
            child: SuperficieFlotanteCampo(
              forma: CircleBorder(),
              child: SizedBox.square(dimension: ControlFlotanteCampo.visible),
            ),
          ),
          _BotonTocable(accion: accion, areaToque: areaToque),
        ],
      ),
    );
  }
}

/// Molécula «grupo de botones sobre el mapa»: varias acciones apiladas en
/// una sola cápsula vertical translúcida de 44 de ancho, separadas por un
/// filo, como «capas» y «mi ubicación» en Apple Maps. Cada acción responde
/// en un cuadrado de [areaToque]; la cápsula visible queda centrada, con
/// [ControlFlotanteCampo.visible] de ancho.
class GrupoBotonesMapaCampo extends StatelessWidget {
  const GrupoBotonesMapaCampo({
    required this.acciones,
    this.areaToque = ObjetivoTactilCampo.minimo,
    super.key,
  });

  final List<AccionMapaCampo> acciones;
  final double areaToque;

  @override
  Widget build(BuildContext context) {
    if (acciones.isEmpty) return const SizedBox.shrink();
    if (acciones.length == 1) {
      return BotonMapaCampo(accion: acciones.single, areaToque: areaToque);
    }
    final paleta = context.paleta;
    // Lo que el área de toque sobresale de la cápsula visible, por lado.
    final sobra = (areaToque - ControlFlotanteCampo.visible) / 2;
    final alto = areaToque * acciones.length;
    return SizedBox(
      width: areaToque,
      height: alto,
      child: Stack(
        children: [
          Positioned(
            top: sobra,
            bottom: sobra,
            left: sobra,
            right: sobra,
            child: ExcludeSemantics(
              child: SuperficieFlotanteCampo(
                forma: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    ControlFlotanteCampo.visible / 2,
                  ),
                ),
                child: Stack(
                  children: [
                    for (var i = 1; i < acciones.length; i++)
                      Positioned(
                        top: areaToque * i - sobra,
                        left: EspaciadoCampo.s,
                        right: EspaciadoCampo.s,
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: paleta.borde,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Column(
            children: [
              for (final a in acciones)
                _BotonTocable(accion: a, areaToque: areaToque),
            ],
          ),
        ],
      ),
    );
  }
}

/// El botón sin fondo propio: responde en [areaToque] y dibuja solo el
/// ícono (el fondo lo pone la superficie de debajo).
class _BotonTocable extends StatelessWidget {
  const _BotonTocable({required this.accion, required this.areaToque});

  final AccionMapaCampo accion;
  final double areaToque;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return IconButton(
      key: accion.clave,
      tooltip: accion.tooltip,
      onPressed: accion.onPressed,
      iconSize: ControlFlotanteCampo.icono,
      color: paleta.texto,
      disabledColor: paleta.textoSecundario.withValues(alpha: 0.45),
      style: IconButton.styleFrom(
        fixedSize: Size.square(areaToque),
        minimumSize: Size.square(areaToque),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
      ),
      icon: Icon(accion.icono),
    );
  }
}
