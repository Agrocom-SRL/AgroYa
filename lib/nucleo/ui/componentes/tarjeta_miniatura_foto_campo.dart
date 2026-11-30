import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'imagen_red_campo.dart';

/// Molécula «tarjeta miniatura con foto»: superficie de radio 18 con la foto
/// arriba (72 de alto, radio 12, concéntrico con el padding de 6), el
/// [titulo] 14/700 y un [dato] mono 12 en el tono secundario («640 ha»).
/// Se usa en filas de tres («Mis campos» del inicio). Sin [onTap] es
/// informativa. El contorno sale del flavor (`bordeTarjetaCompacta`): el
/// cliente no lleva borde.
class TarjetaMiniaturaFotoCampo extends StatelessWidget {
  const TarjetaMiniaturaFotoCampo({
    required this.foto,
    required this.titulo,
    this.dato,
    this.onTap,
    super.key,
  });

  /// `assets/…` o URL (decorativa).
  final String foto;
  final String titulo;
  final String? dato;
  final VoidCallback? onTap;

  static const double altoFoto = 72;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.tarjetaCompacta);
    return Semantics(
      container: true,
      button: onTap != null,
      label: dato == null ? titulo : '$titulo, $dato',
      excludeSemantics: true,
      child: Material(
        color: paleta.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: forma,
          side: context.bordeTarjetaCompacta,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              EspaciadoCampo.xs + 2,
              EspaciadoCampo.xs + 2,
              EspaciadoCampo.xs + 2,
              EspaciadoCampo.rejilla,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(RadioCampo.chip),
                  child: ImagenRedCampo(referencia: foto, alto: altoFoto),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: EspaciadoCampo.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TipografiaCampo.etiquetaCampo.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                      if (dato != null)
                        Text(
                          dato!,
                          style: TipografiaCampo.datoMono.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                    ],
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
