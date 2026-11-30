import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'imagen_red_campo.dart';

/// Molécula «tarjeta foto con progreso» (la tarjeta destacada del inicio del
/// cliente): foto a sangre de [alto] (290 por defecto, radio 26), una
/// [pastilla] de estado arriba a la izquierda y, abajo, una tarjeta blanca
/// (inset 10, radio 18) con el [titulo] 17/800, la [cifra] mono 17/700, la
/// barra de [progreso] (pista `acentoContenedor`, relleno acento), el
/// [detalle] mono 13 y una acción de texto. Con [descripcion], un texto de
/// ayuda bajo el título.
///
/// No calcula nada: [cifra], [progreso] y [detalle] llegan ya armados (el
/// porcentaje y las hectáreas los da el servidor). Sin [progreso] no hay
/// barra. El alto es un mínimo: con el texto al 200 % la tarjeta crece.
class TarjetaFotoProgresoCampo extends StatelessWidget {
  const TarjetaFotoProgresoCampo({
    required this.foto,
    required this.titulo,
    this.pastilla,
    this.descripcion,
    this.cifra,
    this.progreso,
    this.etiquetaProgreso,
    this.detalle,
    this.accion,
    this.onAccion,
    this.alto = altoPredeterminado,
    super.key,
  });

  /// `assets/…` o URL de la foto de fondo (decorativa).
  final String foto;
  final String titulo;

  /// Normalmente un `ChipEstadoMarketplace` con `TonoEstado.sobreFoto`.
  final Widget? pastilla;

  /// Texto corto bajo el título (13/500), para orientar cuando no hay
  /// cifras (el estado vacío).
  final String? descripcion;

  /// Cifra junto al título («62 %»).
  final String? cifra;

  /// De 0 a 1, solo para dibujar la barra.
  final double? progreso;

  /// Lo que anuncia el lector de pantalla para la barra («130 de 210 ha»).
  final String? etiquetaProgreso;

  /// Línea mono bajo la barra («130 de 210 ha»).
  final String? detalle;

  /// Acción de texto a la derecha del detalle («Ver seguimiento»).
  final String? accion;
  final VoidCallback? onAccion;
  final double alto;

  static const double altoPredeterminado = 290;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final valor = progreso?.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(RadioCampo.tarjetaFoto),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: alto),
        child: IntrinsicHeight(
          child: Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: ImagenRedCampo(referencia: foto),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(EspaciadoCampo.m),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: pastilla ?? const SizedBox.shrink(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(EspaciadoCampo.rejilla),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: paleta.superficie,
                        borderRadius: BorderRadius.circular(
                          RadioCampo.tarjetaCompacta,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: EspaciadoCampo.l - 2,
                          vertical: EspaciadoCampo.m,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      titulo,
                                      style: TipografiaCampo.tituloSeccion
                                          .copyWith(color: paleta.texto),
                                    ),
                                  ),
                                ),
                                if (cifra != null) ...[
                                  // Con el título partido (texto al 200 %)
                                  // la cifra queda arriba a la derecha y
                                  // bien separada, nunca partida.
                                  const SizedBox(width: EspaciadoCampo.l),
                                  Text(
                                    cifra!,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TipografiaCampo.cifraDato.copyWith(
                                      color: paleta.texto,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (descripcion != null) ...[
                              const SizedBox(height: EspaciadoCampo.xs),
                              Text(
                                descripcion!,
                                style: TipografiaCampo.ayuda.copyWith(
                                  color: paleta.textoSecundario,
                                ),
                              ),
                            ],
                            if (valor != null) ...[
                              const SizedBox(height: EspaciadoCampo.s),
                              Semantics(
                                label: etiquetaProgreso,
                                value: cifra,
                                child: ExcludeSemantics(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      RadioCampo.capsula,
                                    ),
                                    child: LinearProgressIndicator(
                                      value: valor,
                                      minHeight: EspaciadoCampo.s,
                                      backgroundColor: paleta.acentoContenedor,
                                      color: paleta.acento,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            if (detalle != null || accion != null) ...[
                              const SizedBox(height: EspaciadoCampo.xs),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: EspaciadoCampo.s,
                                children: [
                                  if (detalle != null)
                                    Text(
                                      detalle!,
                                      style: TipografiaCampo.cifraSecundaria
                                          .copyWith(
                                            color: paleta.textoSecundario,
                                          ),
                                    ),
                                  if (accion != null)
                                    TextButton(
                                      key: const ValueKey(
                                        'tarjeta-foto-accion',
                                      ),
                                      onPressed: onAccion,
                                      style: TextButton.styleFrom(
                                        foregroundColor: paleta.acentoTexto,
                                        minimumSize: const Size(
                                          ObjetivoTactilCampo.minimo,
                                          ObjetivoTactilCampo.minimo,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: EspaciadoCampo.s,
                                        ),
                                        textStyle:
                                            TipografiaCampo.etiquetaCampo,
                                      ),
                                      child: Text(accion!),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
