import 'package:flutter/material.dart';

import '../../flavor.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'fila_seleccionable_campo.dart';
import 'hoja_inferior_campo.dart';
import 'marca_elegida_campo.dart';

/// Una opción de [mostrarSelectorOpcionesCampo].
@immutable
class OpcionHojaCampo<T> {
  const OpcionHojaCampo({
    required this.valor,
    required this.texto,
    this.subtitulo,
    this.icono,
    this.miniatura,
  });

  final T valor;
  final String texto;
  final String? subtitulo;
  final IconData? icono;

  /// Imagen de la opción (`MiniaturaCultivoCampo`): con ella, las opciones
  /// van en filas `FilaSeleccionableCampo` con la miniatura a la izquierda.
  final Widget? miniatura;
}

/// Abre una hoja inferior con una lista de opciones de elección única —
/// reemplaza un `AlertDialog` con radios o un menú desplegable largo
/// (principio "sin sobrecarga": el menor uso posible de diálogos). Cada fila
/// es un objetivo táctil de 48 en el cliente y 56 en el operador; la opción
/// elegida va en 700 y lleva la marca ámbar de lo elegido
/// ([MarcaElegidaCampo]). Si alguna opción trae
/// [OpcionHojaCampo.miniatura], todas van como `FilaSeleccionableCampo`
/// (miniatura de 56, título y la elegida en green-100 con borde y la marca
/// ámbar), separadas por 8. Devuelve el [T]
/// elegido, o `null` si se cierra sin elegir.
Future<T?> mostrarSelectorOpcionesCampo<T>({
  required BuildContext context,
  required String titulo,
  required List<OpcionHojaCampo<T>> opciones,
  T? seleccionado,
}) {
  return mostrarHojaInferiorCampo<T>(
    context: context,
    builder: (context) {
      final paleta = context.paleta;
      final conMiniatura = opciones.any((o) => o.miniatura != null);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TipografiaCampo.tituloSeccion.copyWith(color: paleta.texto),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          for (final (i, opcion) in opciones.indexed)
            if (conMiniatura) ...[
              if (i > 0) const SizedBox(height: EspaciadoCampo.s),
              FilaSeleccionableCampo(
                titulo: opcion.texto,
                detalle: opcion.subtitulo,
                miniatura: opcion.miniatura,
                icono: opcion.icono,
                seleccionada: opcion.valor == seleccionado,
                onTap: () => Navigator.of(context).pop(opcion.valor),
              ),
            ] else
              _FilaOpcion<T>(
                opcion: opcion,
                elegida: opcion.valor == seleccionado,
                onTap: () => Navigator.of(context).pop(opcion.valor),
              ),
        ],
      );
    },
  );
}

class _FilaOpcion<T> extends StatelessWidget {
  const _FilaOpcion({
    required this.opcion,
    required this.elegida,
    required this.onTap,
  });

  final OpcionHojaCampo<T> opcion;
  final bool elegida;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RadioCampo.media),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: context.temaCampo.flavor == Flavor.operador
                ? ObjetivoTactilCampo.guantes
                : ObjetivoTactilCampo.minimo,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.s),
            child: Row(
              children: [
                if (opcion.icono != null) ...[
                  Icon(opcion.icono, size: 22, color: paleta.textoSecundario),
                  const SizedBox(width: EspaciadoCampo.m),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        opcion.texto,
                        style: TipografiaCampo.cuerpo.copyWith(
                          color: paleta.texto,
                          fontWeight: elegida
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      if (opcion.subtitulo != null)
                        Text(
                          opcion.subtitulo!,
                          style: TipografiaCampo.cuerpoSecundario.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                    ],
                  ),
                ),
                if (elegida) const MarcaElegidaCampo(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
