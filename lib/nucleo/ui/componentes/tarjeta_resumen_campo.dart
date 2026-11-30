import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'imagen_red_campo.dart';

/// Átomo «fila de resumen»: la etiqueta en el tono secundario a la
/// izquierda y el valor en 14/700 a la derecha («Propiedad · El Palmar ·
/// Soya»). Con el texto muy ampliado el valor baja a su propia línea. El
/// lector de pantalla la lee como «etiqueta: valor».
class FilaResumenCampo extends StatelessWidget {
  const FilaResumenCampo({
    required this.etiqueta,
    required this.valor,
    super.key,
  });

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    final nombre = Text(
      etiqueta,
      style: TipografiaCampo.etiquetaCampo.copyWith(
        color: paleta.textoSecundario,
        fontWeight: FontWeight.w500,
      ),
    );
    final dato = Text(
      valor,
      textAlign: ampliado ? TextAlign.start : TextAlign.end,
      style: TipografiaCampo.etiquetaCampo.copyWith(color: paleta.texto),
    );
    return Semantics(
      label: '$etiqueta: $valor',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.xs / 2),
        child: ampliado
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [nombre, dato],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  nombre,
                  const SizedBox(width: EspaciadoCampo.m),
                  Expanded(child: dato),
                ],
              ),
      ),
    );
  }
}

/// Molécula «tarjeta de resumen»: [FilaResumenCampo] apiladas sobre una
/// superficie de radio 18, para repasar lo elegido antes de confirmar.
///
/// Con [titulo] lleva arriba un encabezado: la miniatura de [foto] (56,
/// radio 12, decorativa), el título 14/700 y el [subtitulo] en mono 13
/// («El Palmar», «420 ha · Soya»), separado de las filas por un divisor.
class TarjetaResumenCampo extends StatelessWidget {
  const TarjetaResumenCampo({
    required this.filas,
    this.titulo,
    this.subtitulo,
    this.foto,
    super.key,
  });

  final List<FilaResumenCampo> filas;
  final String? titulo;
  final String? subtitulo;

  /// `assets/…` o URL; solo se muestra con [titulo].
  final String? foto;

  /// Lado de la miniatura del encabezado.
  static const double ladoFoto = 56;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: EspaciadoCampo.l,
        vertical: EspaciadoCampo.m,
      ),
      decoration: BoxDecoration(
        color: paleta.superficie,
        borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
        border: Border.all(color: paleta.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (titulo != null) ...[
            _Encabezado(titulo: titulo!, subtitulo: subtitulo, foto: foto),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.m),
              child: Divider(height: 1, thickness: 1, color: paleta.borde),
            ),
          ],
          ...filas,
        ],
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.titulo, this.subtitulo, this.foto});

  final String titulo;
  final String? subtitulo;
  final String? foto;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    const lado = TarjetaResumenCampo.ladoFoto;
    return Semantics(
      label: subtitulo == null ? titulo : '$titulo, $subtitulo',
      excludeSemantics: true,
      child: Row(
        children: [
          if (foto != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(RadioCampo.chip),
              child: SizedBox.square(
                dimension: lado,
                child: ImagenRedCampo(
                  referencia: foto!,
                  ancho: lado,
                  alto: lado,
                ),
              ),
            ),
            const SizedBox(width: EspaciadoCampo.m),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TipografiaCampo.etiquetaCampo.copyWith(
                    color: paleta.texto,
                  ),
                ),
                if (subtitulo != null)
                  Text(
                    subtitulo!,
                    style: TipografiaCampo.cifraSecundaria.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
