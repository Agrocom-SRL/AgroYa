import 'package:flutter/material.dart';

import '../../ui/componentes/ilustracion_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';

/// Estado vacío de una lista (pantalla 20 del diseño): ícono en un
/// contenedor tonal de 88, título, un texto con un dato útil y, si hay una
/// salida, una acción principal. Orienta: dice qué falta y qué hacer.
///
/// Con [ilustracion] (Storyset), el dibujo ocupa el ancho de la pantalla en
/// lugar del contenedor del ícono y todo el estado se centra; si el archivo
/// no está, se ve el ícono. Va dentro de un scroll, así que con el texto
/// ampliado no desborda.
///
/// Sin [etiquetaAccion] queda como un aviso sin botón (la lista simplemente
/// no tiene nada todavía).
class EstadoVacioMarketplace extends StatelessWidget {
  const EstadoVacioMarketplace({
    required this.icono,
    required this.titulo,
    this.detalle,
    this.ilustracion,
    this.etiquetaAccion,
    this.alAccion,
    super.key,
  }) : assert(
         (etiquetaAccion == null) == (alAccion == null),
         'La etiqueta y la acción van juntas',
       );

  final IconData icono;
  final String titulo;
  final String? detalle;

  /// Dibujo que reemplaza al ícono.
  final IlustracionCampo? ilustracion;

  /// Texto del botón principal, p. ej. «Ver lotes en el mapa».
  final String? etiquetaAccion;
  final VoidCallback? alAccion;

  /// Lado del contenedor tonal del ícono.
  static const double ladoContenedor = 88;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final centrado = ilustracion != null;
    final alineacion = centrado ? TextAlign.center : TextAlign.start;
    final iconoContenedor = Container(
      width: ladoContenedor,
      height: ladoContenedor,
      decoration: BoxDecoration(
        color: paleta.acentoContenedor,
        borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
      ),
      child: Icon(
        icono,
        size: EspaciadoCampo.xl + EspaciadoCampo.s,
        color: paleta.sobreAcentoContenedor,
      ),
    );
    return LayoutBuilder(
      builder: (context, c) {
        final margen = centrado
            ? EspaciadoCampo.margenLateral(c.maxWidth)
            : EspaciadoCampo.xl;
        final alto = c.hasBoundedHeight
            ? c.maxHeight
            : MediaQuery.sizeOf(context).height;
        return Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: margen,
              vertical: EspaciadoCampo.xl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: IlustracionMedidasCampo.anchoMaximo,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: centrado
                    ? CrossAxisAlignment.stretch
                    : CrossAxisAlignment.start,
                children: [
                  if (ilustracion != null)
                    IlustracionEstadoCampo(
                      ilustracion: ilustracion!,
                      altoDisponible: alto,
                      respaldo: Center(child: iconoContenedor),
                    )
                  else
                    ExcludeSemantics(child: iconoContenedor),
                  const SizedBox(height: EspaciadoCampo.xl),
                  Semantics(
                    header: true,
                    child: Text(
                      titulo,
                      textAlign: alineacion,
                      style: texto.headlineSmall,
                    ),
                  ),
                  if (detalle != null) ...[
                    const SizedBox(height: EspaciadoCampo.s),
                    Text(
                      detalle!,
                      textAlign: alineacion,
                      style: texto.bodyLarge?.copyWith(
                        color: paleta.textoSecundario,
                      ),
                    ),
                  ],
                  if (etiquetaAccion != null) ...[
                    const SizedBox(height: EspaciadoCampo.xl),
                    FilledButton(
                      key: const ValueKey('estado-vacio-accion'),
                      onPressed: alAccion,
                      child: Text(etiquetaAccion!),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
