import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'cifra_campo.dart';
import 'icono_burbuja_campo.dart';

/// Molécula «tarjeta de total»: el monto que resume una decisión («Total
/// estimado · Bs 16.800»), sobre el verde profundo de la cabecera (green-900
/// en el cliente) con texto blanco. Debajo, el cálculo en mono
/// («210 ha × Bs 80») y, tras un divisor en el acento, una [nota] que
/// aclara qué es y qué no es ese monto.
///
/// Con [liviana] es la variante de la negociación: superficie blanca con el
/// borde de la tarjeta compacta, casilla green-100 con el ícono del total,
/// el [titulo] como rótulo chico, la [cifra] en mono 26/700 con la
/// [moneda] delante en Manrope, el cálculo en el tono secundario y la
/// [nota] como una línea breve con ícono de información. No compite con la
/// acción principal (regla 60/30/10: nada de bloques verdes grandes).
///
/// No calcula nada: la cifra llega armada (y en `Decimal`, ADR 0002) desde
/// quien la usa. El lector de pantalla la lee como un solo bloque.
class TarjetaTotalCampo extends StatelessWidget {
  const TarjetaTotalCampo({
    required this.titulo,
    required this.cifra,
    this.detalle,
    this.nota,
    this.claveCifra,
    this.liviana = false,
    this.moneda,
    super.key,
  });

  /// Variante clara (superficie, cifra destacada) para la negociación.
  final bool liviana;

  /// Moneda que va antes de la [cifra] en la variante [liviana] («Bs»); la
  /// [cifra] llega entonces sin ella («4.840»).
  final String? moneda;

  /// «Total estimado».
  final String titulo;

  /// El monto, ya formateado («Bs 16.800»).
  final String cifra;

  /// El cálculo, en mono («210 ha × Bs 80»).
  final String? detalle;

  /// Aclaración bajo un divisor (pago fuera de la app, precio final).
  final String? nota;

  /// Clave de la cifra, para pruebas.
  final Key? claveCifra;

  @override
  Widget build(BuildContext context) {
    if (liviana) return _liviana(context);
    final paleta = context.paleta;
    final secundario = paleta.sobreCabeceraSecundario;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(EspaciadoCampo.l),
        decoration: BoxDecoration(
          color: paleta.cabecera,
          borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: TipografiaCampo.ayuda.copyWith(
                color: secundario,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.rejilla),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                cifra,
                key: claveCifra,
                style: TipografiaCampo.cifraHeroe.copyWith(
                  color: paleta.sobreCabecera,
                ),
              ),
            ),
            if (detalle != null) ...[
              const SizedBox(height: EspaciadoCampo.xs),
              Text(
                detalle!,
                style: TipografiaCampo.cifraSecundaria.copyWith(
                  color: secundario,
                ),
              ),
            ],
            if (nota != null) ...[
              const SizedBox(height: EspaciadoCampo.rejilla),
              Divider(height: 1, thickness: 1, color: paleta.acento),
              const SizedBox(height: EspaciadoCampo.rejilla),
              Text(
                nota!,
                style: TipografiaCampo.ayuda.copyWith(color: secundario),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _liviana(BuildContext context) {
    final paleta = context.paleta;
    final secundario = paleta.textoSecundario;
    return MergeSemantics(
      child: Material(
        color: paleta.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
          side: context.bordeTarjetaCompacta,
        ),
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const IconoBurbujaCampo(Icons.receipt_long_outlined),
                  const SizedBox(width: EspaciadoCampo.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          style: TipografiaCampo.etiqueta.copyWith(
                            color: secundario,
                          ),
                        ),
                        const SizedBox(height: EspaciadoCampo.xs),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: CifraCampo(
                            key: claveCifra,
                            valor: cifra,
                            prefijo: moneda,
                            estilo: TipografiaCampo.cifraGrande,
                          ),
                        ),
                        if (detalle != null) ...[
                          const SizedBox(height: EspaciadoCampo.xs),
                          Text(
                            detalle!,
                            style: TipografiaCampo.ayuda.copyWith(
                              color: secundario,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (nota != null) ...[
                const SizedBox(height: EspaciadoCampo.m),
                Divider(height: 1, thickness: 1, color: paleta.borde),
                const SizedBox(height: EspaciadoCampo.m),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: secundario,
                    ),
                    const SizedBox(width: EspaciadoCampo.s),
                    Expanded(
                      child: Text(
                        nota!,
                        style: TipografiaCampo.ayuda.copyWith(
                          color: secundario,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
