import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Molécula «fila seleccionable»: una fila de superficie de radio 18 con un
/// ícono en el acento, un título 14/700 y un [detalle] en mono 13
/// secundario («420 ha · Soya»). Elegida, toma el fondo `acentoContenedor`,
/// el borde de 1,5 en el acento y un check: el estado no depende solo del
/// color. Sirve para elegir una entre varias (propiedad, contacto).
///
/// Sin [onTap] es una fila informativa (el resumen de la propiedad elegida);
/// con [detalleAlLado] el detalle va a la derecha del título.
class FilaSeleccionableCampo extends StatelessWidget {
  const FilaSeleccionableCampo({
    required this.titulo,
    this.detalle,
    this.icono,
    this.seleccionada = false,
    this.onTap,
    this.detalleAlLado = false,
    super.key,
  });

  final String titulo;
  final String? detalle;
  final IconData? icono;
  final bool seleccionada;
  final VoidCallback? onTap;
  final bool detalleAlLado;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    final alLado = detalleAlLado && !ampliado;
    final colorTitulo = seleccionada
        ? paleta.sobreAcentoContenedor
        : paleta.texto;
    final textoTitulo = Text(
      titulo,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TipografiaCampo.etiquetaCampo.copyWith(color: colorTitulo),
    );
    final textoDetalle = detalle == null
        ? null
        : Text(
            detalle!,
            maxLines: alLado ? 1 : 3,
            overflow: TextOverflow.ellipsis,
            textAlign: alLado ? TextAlign.end : TextAlign.start,
            style: TipografiaCampo.cifraSecundaria.copyWith(
              color: paleta.textoSecundario,
            ),
          );
    return Semantics(
      button: onTap != null,
      selected: onTap == null ? null : seleccionada,
      inMutuallyExclusiveGroup: onTap != null,
      label: detalle == null ? titulo : '$titulo, $detalle',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: seleccionada ? paleta.acentoContenedor : paleta.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
          side: BorderSide(
            color: seleccionada ? paleta.acento : paleta.borde,
            width: seleccionada ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.guantes,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.l,
                vertical: EspaciadoCampo.m,
              ),
              child: Row(
                children: [
                  if (icono != null) ...[
                    Icon(icono, color: paleta.acento),
                    const SizedBox(width: EspaciadoCampo.rejilla),
                  ],
                  if (alLado) ...[
                    Expanded(child: textoTitulo),
                    if (textoDetalle != null) ...[
                      const SizedBox(width: EspaciadoCampo.s),
                      Flexible(child: textoDetalle),
                    ],
                  ] else
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [textoTitulo, ?textoDetalle],
                      ),
                    ),
                  if (seleccionada) ...[
                    const SizedBox(width: EspaciadoCampo.s),
                    Icon(Icons.check_circle_rounded, color: paleta.acento),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
