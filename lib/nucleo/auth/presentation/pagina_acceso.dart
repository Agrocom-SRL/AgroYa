import 'package:flutter/material.dart';

import '../../ui/componentes/encabezado_de_marca.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';

/// Plantilla única de las páginas de acceso (ingreso, registro, recuperación
/// de acceso y «Ya tienes una cuenta»): una página completa, igual en las dos
/// apps. Arriba va la marca compacta con su distintivo («Cliente» u
/// «Operador»), después el contenido y, si hay, una sola acción fija abajo
/// que sube con el teclado y respeta el área segura.
///
/// Solo cambian el tema (claro en cliente, modo campo en operador), los
/// textos y los pasos propios de cada app; la estructura es la misma.
///
/// Con [desplazable] el contenido se desplaza bajo la marca; sin él, el
/// [child] trae su propio desplazamiento y barra de acciones (el registro por
/// pasos) y la marca se oculta con el teclado abierto.
class PaginaAcceso extends StatelessWidget {
  const PaginaAcceso({
    required this.rol,
    required this.child,
    this.accion,
    this.conVolver = false,
    this.desplazable = true,
    super.key,
  });

  final RolApp rol;

  /// Contenido de la página.
  final Widget child;

  /// Acción principal fija abajo (un `BarraAccionesCampo`).
  final Widget? accion;

  /// Muestra la flecha para volver junto a la marca.
  final bool conVolver;

  final bool desplazable;

  /// Ancho máximo del formulario.
  static const double anchoFormulario = 440;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final media = MediaQuery.of(context);
    final margen = EspaciadoCampo.margenLateral(media.size.width);
    final tecladoAbierto = media.viewInsets.bottom > 0;
    final marca = _Entrada(
      indice: 0,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          margen,
          EspaciadoCampo.m,
          margen,
          EspaciadoCampo.s,
        ),
        child: Row(
          children: [
            if (conVolver)
              IconButton(
                key: const Key('acceso-volver'),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                constraints: const BoxConstraints.tightFor(
                  width: ObjetivoTactilCampo.guantes,
                  height: ObjetivoTactilCampo.guantes,
                ),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            Expanded(child: EncabezadoDeMarca(rol: rol, compacto: true)),
          ],
        ),
      ),
    );
    final cuerpo = desplazable
        ? SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              margen,
              EspaciadoCampo.l,
              margen,
              EspaciadoCampo.xl,
            ),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: _Entrada(indice: 1, child: child),
          )
        : child;
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: SafeArea(
        bottom: accion == null && desplazable,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: anchoFormulario + 80),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (desplazable || !tecladoAbierto) marca,
                Expanded(
                  child: desplazable
                      ? Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: anchoFormulario + 80,
                            ),
                            child: cuerpo,
                          ),
                        )
                      : cuerpo,
                ),
                ?accion,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Entrada escalonada y corta: el bloque sube unos puntos y aparece. Sin
/// movimiento si el sistema pide reducirlo.
class _Entrada extends StatelessWidget {
  const _Entrada({required this.indice, required this.child});

  final int indice;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duracion = MovimientoCampo.duracion(
      context,
      Duration(milliseconds: 160 + 60 * indice),
    );
    if (duracion == Duration.zero) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duracion,
      curve: MovimientoCampo.entrada,
      builder: (context, t, hijo) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - t)),
          child: hijo,
        ),
      ),
      child: child,
    );
  }
}
