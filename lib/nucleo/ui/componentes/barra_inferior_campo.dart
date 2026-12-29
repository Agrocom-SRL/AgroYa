import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'navegacion_adaptativa_campo.dart';

/// Organismo «barra inferior» de cuatro destinos: el destino activo lleva una
/// píldora de 30 de alto detrás del ícono relleno (`navegacionActiva`, ancho
/// de `TemaCampo.anchoIndicadorNavegacion`) y su etiqueta en 12/800; los
/// demás, ícono de línea y etiqueta 12/600 atenuados. En el `operador` la
/// píldora es tonal (56); en el `cliente`, verde profundo con el ícono blanco
/// (64).
/// Sobre la píldora del destino activo va una línea `ambar` de
/// [anchoMarcaAmbar] × [altoMarcaAmbar] al pie (el acento, ADR 0060; ≥ 3:1
/// sobre `navegacionActiva`); la píldora sigue siendo la señal principal.
/// Cada destino mide al menos 64 de alto, por encima del objetivo táctil
/// mínimo. La etiqueta crece con el texto escalado hasta
/// [escalaMaximaEtiqueta] y nunca se corta: si aun así no cabe, se reduce a
/// su ancho. El lector de pantalla la lee completa.
class BarraInferiorCampo extends StatelessWidget {
  const BarraInferiorCampo({
    required this.destinos,
    required this.indice,
    required this.onSeleccionar,
    super.key,
  }) : assert(destinos.length >= 2 && destinos.length <= 5);

  final List<DestinoCampo> destinos;
  final int indice;
  final ValueChanged<int> onSeleccionar;

  /// Alto del indicador (sistema visual, «Barra inferior»); el ancho sale
  /// del `TemaCampo`.
  static const double altoIndicador = 30;

  /// Línea ámbar de la pestaña activa, al pie de la píldora.
  static const double anchoMarcaAmbar = 16;
  static const double altoMarcaAmbar = 3;

  /// Tope del escalado de las etiquetas (como la barra de Material).
  static const double escalaMaximaEtiqueta = 1.3;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: paleta.superficie,
        border: Border(top: BorderSide(color: paleta.borde)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < destinos.length; i++)
              Expanded(
                child: _Destino(
                  destino: destinos[i],
                  activo: i == indice,
                  posicion: i + 1,
                  total: destinos.length,
                  onTap: () => onSeleccionar(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Destino extends StatelessWidget {
  const _Destino({
    required this.destino,
    required this.activo,
    required this.posicion,
    required this.total,
    required this.onTap,
  });

  final DestinoCampo destino;
  final bool activo;
  final int posicion;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Semantics(
      button: true,
      selected: activo,
      label: destino.etiqueta,
      hint: '$posicion / $total',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.s),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: MovimientoCampo.duracion(
                    context,
                    MovimientoCampo.rapida,
                  ),
                  curve: MovimientoCampo.entrada,
                  width: context.temaCampo.anchoIndicadorNavegacion,
                  height: BarraInferiorCampo.altoIndicador,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: activo
                        ? paleta.navegacionActiva
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      BarraInferiorCampo.altoIndicador / 2,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Activo, el ícono sube para dejar aire a la línea.
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: activo
                              ? BarraInferiorCampo.altoMarcaAmbar * 2
                              : 0,
                        ),
                        child: Icon(
                          activo ? destino.iconoActivo : destino.icono,
                          size: 22,
                          color: activo
                              ? paleta.sobreNavegacionActiva
                              : paleta.textoSecundario,
                        ),
                      ),
                      if (activo)
                        Positioned(
                          bottom: BarraInferiorCampo.altoMarcaAmbar,
                          child: Container(
                            key: const Key('barra-inferior-marca-ambar'),
                            width: BarraInferiorCampo.anchoMarcaAmbar,
                            height: BarraInferiorCampo.altoMarcaAmbar,
                            decoration: BoxDecoration(
                              color: paleta.ambar,
                              borderRadius: BorderRadius.circular(
                                BarraInferiorCampo.altoMarcaAmbar / 2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.xs),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: EspaciadoCampo.xs,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      destino.etiqueta,
                      maxLines: 1,
                      textScaler: MediaQuery.textScalerOf(context).clamp(
                        maxScaleFactor: BarraInferiorCampo.escalaMaximaEtiqueta,
                      ),
                      style: TipografiaCampo.etiqueta.copyWith(
                        fontWeight: activo ? FontWeight.w800 : FontWeight.w600,
                        color: activo
                            ? paleta.etiquetaNavegacionActiva
                            : paleta.textoSecundario,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
