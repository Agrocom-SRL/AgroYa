import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Átomo «filtro»: una cápsula liviana para filtrar una lista («Todas 6»,
/// «Activas 2»). Se ponen varios en un `Wrap`: con el texto al 200 % pasan
/// a la línea siguiente en vez de cortar una palabra.
///
/// Elegido: green-100 con borde de 1,5 en el acento y el texto green-900 en
/// 800 (el estado no depende solo del color: cambian también el grosor del
/// borde y el peso del texto); sin elegir: superficie con el borde de la
/// tarjeta y el texto en 600. Sin check, para que «Todas · Activas ·
/// Terminadas» con su cifra entren en una fila de un teléfono de 360. La [cifra], si la hay, va en mono después de la
/// etiqueta. El área táctil mide [alto] (48 en el cliente; el piloto pasa
/// 56 o 72) aunque la cápsula visible sea 12 más baja.
class FiltroChipCampo extends StatelessWidget {
  const FiltroChipCampo({
    required this.etiqueta,
    required this.seleccionado,
    required this.onTap,
    this.cifra,
    this.alto = ObjetivoTactilCampo.minimo,
    super.key,
  });

  final String etiqueta;
  final bool seleccionado;
  final VoidCallback onTap;

  /// Cuántos elementos deja ver el filtro.
  final int? cifra;

  /// Alto del área táctil.
  final double alto;

  /// Lo que el área táctil excede a la cápsula visible.
  static const double margenTactil = EspaciadoCampo.m;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final tinta = seleccionado ? paleta.sobreAcentoContenedor : paleta.texto;
    return Semantics(
      button: true,
      selected: seleccionado,
      label: cifra == null ? etiqueta : '$etiqueta, $cifra',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!seleccionado) HapticaCampo.seleccion();
          onTap();
        },
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: alto),
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: MovimientoCampo.duracion(
                context,
                MovimientoCampo.rapida,
              ),
              curve: MovimientoCampo.movimiento,
              padding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.rejilla,
                vertical: EspaciadoCampo.xs,
              ),
              decoration: BoxDecoration(
                color: seleccionado
                    ? paleta.acentoContenedor
                    : paleta.superficie,
                borderRadius: BorderRadius.circular(RadioCampo.capsula),
                border: Border.all(
                  color: seleccionado ? paleta.acento : paleta.borde,
                  width: seleccionado ? 1.5 : 1,
                ),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: alto - margenTactil - EspaciadoCampo.s,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: etiqueta,
                              style: TipografiaCampo.etiquetaCampo.copyWith(
                                color: tinta,
                                fontWeight: seleccionado
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                            if (cifra != null)
                              TextSpan(
                                text: ' $cifra',
                                style: TipografiaCampo.cifraSecundaria.copyWith(
                                  color: seleccionado
                                      ? tinta
                                      : paleta.textoSecundario,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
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
