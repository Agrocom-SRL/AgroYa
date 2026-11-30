import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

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
class TarjetaResumenCampo extends StatelessWidget {
  const TarjetaResumenCampo({required this.filas, super.key});

  final List<FilaResumenCampo> filas;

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
        children: filas,
      ),
    );
  }
}
