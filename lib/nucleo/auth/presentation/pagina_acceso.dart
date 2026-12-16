import 'package:flutter/material.dart';

import '../../ui/componentes/armazon_cabecera_plana_campo.dart';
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

  /// Muestra la flecha para volver, en su propia fila sobre la marca.
  final bool conVolver;

  final bool desplazable;

  /// Ancho máximo del formulario; en tableta la página se centra con él y no
  /// se estira a todo el ancho.
  static const double anchoFormulario = 440;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final media = MediaQuery.of(context);
    final margen = EspaciadoCampo.margenLateral(media.size.width);
    final tecladoAbierto = media.viewInsets.bottom > 0;
    // Con el texto muy ampliado, el registro por pasos (que ya gasta alto en
    // su barra y su formulario) deja la marca en su mínima expresión.
    final ampliado = !desplazable && media.textScaler.scale(10) > 13;
    final marca = _Entrada(
      indice: 0,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          margen,
          conVolver ? 0 : EspaciadoCampo.m,
          margen,
          EspaciadoCampo.s,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (conVolver)
              // Su propia fila: la marca queda al mismo margen que en el
              // ingreso. La flecha sobresale para alinear su trazo con el
              // texto sin perder el objetivo táctil.
              Transform.translate(
                offset: const Offset(-EspaciadoCampo.m, 0),
                child: IconButton(
                  key: const Key('acceso-volver'),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  constraints: const BoxConstraints.tightFor(
                    width: ObjetivoTactilCampo.guantes,
                    height: ObjetivoTactilCampo.guantes,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              ),
            EncabezadoDeMarca(rol: rol, compacto: true, reducido: ampliado),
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
            constraints: BoxConstraints(maxWidth: anchoFormulario + 2 * margen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  // La estructura no cambia con el teclado: si el cuerpo
                  // cambiara de lugar en el árbol, Flutter lo volvería a
                  // crear y el campo enfocado perdería el foco, con lo que el
                  // teclado se cerraría apenas abierto. Solo la marca se
                  // pliega.
                  child: ArmazonCabeceraPlanaCampo(
                    cabecera: (desplazable || !tecladoAbierto)
                        ? marca
                        : const SizedBox.shrink(),
                    cuerpo: cuerpo,
                  ),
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
