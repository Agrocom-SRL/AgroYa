import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'cifra_campo.dart';

/// Molécula «precio de la contraparte»: la oferta vigente de la otra parte
/// de la negociación, bien visible en el cuerpo (no apretada en la
/// cabecera). Superficie ámbar tenue (`ambarContenedor`, el 10 % de acento:
/// es lo que se responde), radio 18, con el [icono] de quién propone y el
/// [titulo] («Precio del cliente», «Su oferta») en 14/700 del tono sobre
/// ámbar; debajo, la [cifra] en mono 36/700 con la [moneda] delante en
/// Manrope y la [unidad] pegada («/ha»), y el [detalle] en 13
/// («Total Bs 4.840 · 40 ha»).
///
/// No calcula nada: recibe las cifras ya formateadas desde un `Decimal`
/// (ADR 0002). El lector de pantalla la lee como un solo bloque.
class TarjetaPrecioContraparteCampo extends StatelessWidget {
  const TarjetaPrecioContraparteCampo({
    required this.titulo,
    required this.cifra,
    this.moneda,
    this.unidad,
    this.detalle,
    this.icono = Icons.person_outline_rounded,
    this.claveCifra,
    super.key,
  });

  /// «Precio del cliente».
  final String titulo;

  /// Solo el número («121»).
  final String cifra;

  /// «Bs», antes de la cifra.
  final String? moneda;

  /// «/ha», pegada a la cifra.
  final String? unidad;

  /// El total u otra línea de apoyo.
  final String? detalle;

  /// Quién propone: persona para el cliente, dron para el operador.
  final IconData icono;

  /// Clave de la cifra, para pruebas.
  final Key? claveCifra;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final tinta = paleta.sobreAmbarContenedor;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: paleta.ambarContenedor,
          border: Border.all(color: paleta.bordeTarjeta),
          borderRadius: BorderRadius.circular(RadioCampo.cuadro),
        ),
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icono, size: 18, color: tinta),
                  const SizedBox(width: EspaciadoCampo.s),
                  Expanded(
                    child: Text(
                      titulo,
                      style: TipografiaCampo.etiquetaCampo.copyWith(
                        color: tinta,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: EspaciadoCampo.s),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: CifraCampo(
                  key: claveCifra,
                  valor: cifra,
                  prefijo: moneda,
                  unidad: unidad,
                  estilo: TipografiaCampo.cifraHeroe,
                  color: paleta.texto,
                ),
              ),
              if (detalle != null) ...[
                const SizedBox(height: EspaciadoCampo.xs),
                Text(
                  detalle!,
                  style: TipografiaCampo.ayuda.copyWith(color: tinta),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
