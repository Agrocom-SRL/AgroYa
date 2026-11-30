import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Molécula «tarjeta de total»: el monto que resume una decisión («Total
/// estimado · Bs 16.800»), sobre el verde profundo de la cabecera (green-900
/// en el cliente) con texto blanco. Debajo, el cálculo en mono
/// («210 ha × Bs 80») y, tras un divisor en el acento, una [nota] que
/// aclara qué es y qué no es ese monto.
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
    super.key,
  });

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
}
