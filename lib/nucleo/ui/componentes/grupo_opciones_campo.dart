import 'package:flutter/material.dart';

import '../tokens_campo.dart';
import 'opcion_seleccionable_campo.dart';

/// Una opción de [GrupoOpcionesCampo]: su valor, la etiqueta y, si tiene, su
/// ícono propio.
class OpcionCampo<T> {
  const OpcionCampo(this.valor, this.etiqueta, {this.icono});

  final T valor;
  final String etiqueta;
  final IconData? icono;
}

/// Molécula «grupo de opciones» con [OpcionSeleccionableCampo]:
///
/// - [GrupoOpcionesCampo.segmentado]: una sola elegida, las opciones reparten
///   el ancho en partes iguales («Líquido | Sólido», «Limpio | Con
///   obstáculos»).
/// - [GrupoOpcionesCampo.chips]: varias elegidas, en filas que se acomodan al
///   ancho («Herbicida», «Fungicida»…).
///
/// Lo visible de cada casilla es compacto (40 en el cliente, 48 en el
/// operador) y su área táctil llega a 48 o 56; la elegida lleva la marca ámbar
/// ([OpcionSeleccionableCampo]). Sin estado propio: la selección la guarda el
/// cubit de la pantalla.
class GrupoOpcionesCampo<T> extends StatelessWidget {
  /// Selección única con las opciones a lo ancho.
  GrupoOpcionesCampo.segmentado({
    required this.opciones,
    required T? seleccionado,
    required ValueChanged<T> onSeleccionar,
    super.key,
  }) : seleccionados = {?seleccionado},
       _multiple = false,
       _alSeleccionar = onSeleccionar,
       _alCambiar = null;

  /// Selección múltiple en chips; [onCambiar] recibe el conjunto nuevo.
  const GrupoOpcionesCampo.chips({
    required this.opciones,
    required this.seleccionados,
    required ValueChanged<Set<T>> onCambiar,
    super.key,
  }) : _multiple = true,
       _alSeleccionar = null,
       _alCambiar = onCambiar;

  final List<OpcionCampo<T>> opciones;
  final Set<T> seleccionados;
  final bool _multiple;
  final ValueChanged<T>? _alSeleccionar;
  final ValueChanged<Set<T>>? _alCambiar;

  void _tocar(T valor) {
    if (!_multiple) {
      _alSeleccionar!(valor);
      return;
    }
    final nuevo = {...seleccionados};
    if (!nuevo.remove(valor)) nuevo.add(valor);
    _alCambiar!(nuevo);
  }

  @override
  Widget build(BuildContext context) {
    OpcionSeleccionableCampo casilla(
      OpcionCampo<T> o, {
      bool ancha = false,
      bool apilada = false,
    }) => OpcionSeleccionableCampo(
      key: ValueKey('opcion-${o.valor}'),
      etiqueta: o.etiqueta,
      icono: o.icono,
      seleccionada: seleccionados.contains(o.valor),
      expandida: ancha,
      apilada: apilada,
      onTap: () => _tocar(o.valor),
    );

    if (_multiple) {
      // Entre filas no se suma espacio: el margen táctil de cada casilla
      // ya deja 8 entre lo visible de una fila y la siguiente.
      return Wrap(
        spacing: EspaciadoCampo.s,
        children: [for (final o in opciones) casilla(o)],
      );
    }
    // Se mide antes del IntrinsicHeight: si una etiqueta no entra junto a su
    // ícono, todas apilan el ícono encima, para que se vean iguales.
    return LayoutBuilder(
      builder: (context, limites) {
        final ancho =
            (limites.maxWidth - EspaciadoCampo.s * (opciones.length - 1)) /
            opciones.length;
        final apilada =
            limites.hasBoundedWidth &&
            opciones.any(
              (o) =>
                  o.icono != null &&
                  !OpcionSeleccionableCampo.cabeEnFila(
                    context,
                    o.etiqueta,
                    ancho,
                  ),
            );
        return Semantics(
          container: true,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < opciones.length; i++) ...[
                  if (i > 0) const SizedBox(width: EspaciadoCampo.s),
                  Expanded(
                    child: casilla(opciones[i], ancha: true, apilada: apilada),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
