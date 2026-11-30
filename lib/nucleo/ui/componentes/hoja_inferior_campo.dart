import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../colores_campo.dart';
import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Contenido de una hoja inferior: radio 32 arriba, manija de 36×4 y el
/// [child] debajo. Es el patrón de todo lo que va sobre el mapa.
///
/// El contenido va dentro de un scroll acotado a la altura disponible: con
/// el texto del sistema al 200 % (o un [child] con más líneas de las que
/// caben) la hoja se desplaza en vez de desbordar o recortar la última
/// fila — nunca agranda la pantalla más allá de lo que el dedo puede
/// arrastrar. El alto total, con el área segura de abajo incluida, no pasa
/// de [fraccionAltoMaximo] de la pantalla (90 % por defecto; las hojas de
/// opciones cortas, como las del selector de fecha, piden 50 %).
///
/// Con [desplazable] en `false` la hoja no envuelve al [child] en su
/// scroll: el [child] recibe el alto acotado y decide qué parte se desplaza
/// (un `Flexible` con su propio scroll), así un título o una cabecera quedan
/// fijos sobre una lista larga.
class HojaInferiorCampo extends StatelessWidget {
  const HojaInferiorCampo({
    required this.child,
    this.fraccionAltoMaximo = 0.9,
    this.desplazable = true,
    super.key,
  }) : assert(fraccionAltoMaximo > 0 && fraccionAltoMaximo <= 1);

  final Widget child;

  /// Parte de la pantalla que puede ocupar la hoja como mucho.
  final double fraccionAltoMaximo;

  /// La hoja desplaza todo su contenido; en `false`, lo desplaza el [child].
  final bool desplazable;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    // Sin tamaño de pantalla conocido (MediaQuery vacío) no se acota: un
    // máximo de 0 colapsaría la hoja entera.
    final alto = MediaQuery.sizeOf(context).height;
    final altoMaximo = alto > 0
        ? math.max(
            0.0,
            alto * fraccionAltoMaximo - MediaQuery.paddingOf(context).bottom,
          )
        : double.infinity;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ElevacionCampo.superficie(paleta, 2),
        border: Border.all(color: paleta.borde),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(RadioCampo.hoja),
        ),
        boxShadow: ElevacionCampo.sombras(paleta, 3),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: altoMaximo),
          child: desplazable
              ? SingleChildScrollView(child: _contenido(paleta, false))
              : _contenido(paleta, true),
        ),
      ),
    );
  }

  Widget _contenido(PaletaCampo paleta, bool flexible) {
    final cuerpo = Padding(
      padding: const EdgeInsets.fromLTRB(
        EspaciadoCampo.l,
        EspaciadoCampo.l,
        EspaciadoCampo.l,
        EspaciadoCampo.xl,
      ),
      child: child,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: EspaciadoCampo.m),
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: paleta.bordeFuerte,
              borderRadius: BorderRadius.circular(RadioCampo.capsula),
            ),
          ),
        ),
        if (flexible) Flexible(child: cuerpo) else cuerpo,
      ],
    );
  }
}

/// Abre una [HojaInferiorCampo] modal que se arrastra para cerrar, de alto
/// [fraccionAltoMaximo] de la pantalla como mucho (ver [desplazable] en la
/// hoja).
Future<T?> mostrarHojaInferiorCampo<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double fraccionAltoMaximo = 0.9,
  bool desplazable = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: ColoresCampo.visorFoto.withValues(alpha: 0.54),
    sheetAnimationStyle: AnimationStyle(
      duration: MovimientoCampo.duracion(context, MovimientoCampo.lenta),
      curve: MovimientoCampo.entrada,
    ),
    builder: (c) => HojaInferiorCampo(
      fraccionAltoMaximo: fraccionAltoMaximo,
      desplazable: desplazable,
      child: builder(c),
    ),
  );
}
