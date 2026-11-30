import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'grupo_opciones_campo.dart';

/// Átomo «segmentado sobre la cabecera»: para la banda oscura de
/// `CabeceraVerdeCampo`. Contenedor en el acento (green-700) de radio 14 con
/// 4 de relleno; la opción activa va en superficie (radio concéntrico de 10,
/// 40 de alto mínimo) con el texto en el color de cabecera, y todas llevan
/// su ícono además del texto, así el estado no depende solo del color
/// («Lista | Mapa»).
///
/// Sin estado propio: la opción elegida la guarda el cubit de la pantalla.
class SegmentadoSobreCabeceraCampo<T> extends StatelessWidget {
  const SegmentadoSobreCabeceraCampo({
    required this.opciones,
    required this.seleccionado,
    required this.onSeleccionar,
    this.altoMinimo = altoOpcion,
    super.key,
  });

  final List<OpcionCampo<T>> opciones;
  final T seleccionado;
  final ValueChanged<T> onSeleccionar;

  /// Alto mínimo de cada opción; con el relleno, el control mide 48.
  static const double altoOpcion = 40;

  /// Alto mínimo de cada opción en este control: [altoOpcion] en el
  /// cliente; el piloto pide 48 (56 con el relleno, guantes) o más.
  final double altoMinimo;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    const relleno = EspaciadoCampo.xs;
    return Container(
      padding: const EdgeInsets.all(relleno),
      decoration: BoxDecoration(
        // En el oscuro, contenedor tonal y la opción activa en el acento
        // claro: el verde de la cabecera no se lee sobre la superficie
        // oscura. El claro no cambia.
        color: paleta.brillo == Brightness.dark
            ? paleta.acentoContenedor
            : paleta.acento,
        borderRadius: BorderRadius.circular(RadioCampo.media),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final o in opciones)
              Expanded(
                child: _Opcion<T>(
                  opcion: o,
                  altoMinimo: altoMinimo,
                  activa: o.valor == seleccionado,
                  alTocar: () {
                    if (o.valor != seleccionado) {
                      HapticaCampo.seleccion();
                      onSeleccionar(o.valor);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Opcion<T> extends StatelessWidget {
  const _Opcion({
    required this.opcion,
    required this.activa,
    required this.alTocar,
    required this.altoMinimo,
  });

  final OpcionCampo<T> opcion;
  final double altoMinimo;
  final bool activa;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final oscuro = paleta.brillo == Brightness.dark;
    final color = activa
        ? (oscuro ? paleta.sobreAcento : paleta.cabecera)
        : paleta.sobreCabecera;
    final forma = BorderRadius.circular(RadioCampo.media - EspaciadoCampo.xs);
    return Semantics(
      button: true,
      selected: activa,
      inMutuallyExclusiveGroup: true,
      label: opcion.etiqueta,
      excludeSemantics: true,
      child: AnimatedContainer(
        key: ValueKey('segmento-${opcion.valor}'),
        duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
        curve: MovimientoCampo.entrada,
        decoration: BoxDecoration(
          color: activa
              ? (oscuro ? paleta.acento : paleta.superficie)
              : Colors.transparent,
          borderRadius: forma,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: forma,
            onTap: alTocar,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: altoMinimo),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: EspaciadoCampo.s,
                  vertical: EspaciadoCampo.xs,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (opcion.icono != null) ...[
                      Icon(opcion.icono, size: 18, color: color),
                      const SizedBox(width: EspaciadoCampo.xs + 2),
                    ],
                    Flexible(
                      child: Text(
                        opcion.etiqueta,
                        textAlign: TextAlign.center,
                        style: TipografiaCampo.etiquetaCampo.copyWith(
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
