import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'barra_progreso_campo.dart';
import 'cifra_campo.dart';

/// Átomo «dato con cifra» para el pie de una tarjeta de lista: el rótulo en
/// 12/600 secundario y, debajo, la cifra en mono con su unidad en 12. La
/// cifra es 17/700; con [destacado] (el total de la tarjeta) sube a 20/700.
/// Varios van en un `GrupoStatsCampo`, que los apila con el texto ampliado.
class DatoCifraCampo extends StatelessWidget {
  const DatoCifraCampo({
    required this.etiqueta,
    required this.valor,
    this.unidad,
    this.destacado = false,
    super.key,
  });

  final String etiqueta;

  /// Ya formateado (miles con punto, decimal con coma).
  final String valor;
  final String? unidad;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            etiqueta,
            style: TipografiaCampo.minimo.copyWith(
              color: context.paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          CifraCampo(
            valor: valor,
            unidad: unidad,
            estilo: destacado
                ? TipografiaCampo.cifraMedia
                : TipografiaCampo.cifraDato,
          ),
        ],
      ),
    );
  }
}

/// Molécula «avance en hectáreas»: lo hecho en mono 17/700 seguido de «de
/// 85,5 ha» en 13 secundario, el porcentaje en el acento a la derecha
/// («61%», la unidad pegada) y la barra debajo. Con el texto ampliado el
/// porcentaje baja bajo las hectáreas. No calcula: todo llega formateado y
/// [fraccion] solo dibuja la barra.
class AvanceHectareasCampo extends StatelessWidget {
  const AvanceHectareasCampo({
    required this.hecho,
    required this.deTotal,
    required this.porcentaje,
    required this.fraccion,
    required this.etiquetaSemantica,
    super.key,
  });

  /// «52».
  final String hecho;

  /// «de 85,5 ha».
  final String deTotal;

  /// «61», sin el signo.
  final String porcentaje;
  final double fraccion;

  /// Lo que anuncia el lector de pantalla («Avance: 52 de 85,5 ha, 61 %»).
  final String etiquetaSemantica;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final apilado = MediaQuery.textScalerOf(context).scale(10) / 10 >= 1.3;
    final hechas = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: hecho,
            style: TipografiaCampo.cifraDato.copyWith(color: paleta.texto),
          ),
          TextSpan(
            text: ' $deTotal',
            style: TipografiaCampo.cifraSecundaria.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
        ],
      ),
    );
    final cifraPorcentaje = CifraCampo(
      valor: porcentaje,
      unidad: '%',
      unidadPegada: true,
      estilo: TipografiaCampo.cifraDato,
      color: paleta.acentoTexto,
    );
    return Semantics(
      container: true,
      label: etiquetaSemantica,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (apilado) ...[
            hechas,
            cifraPorcentaje,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(child: hechas),
                const SizedBox(width: EspaciadoCampo.s),
                cifraPorcentaje,
              ],
            ),
          const SizedBox(height: EspaciadoCampo.s),
          BarraProgresoCampo(fraccion: fraccion),
        ],
      ),
    );
  }
}
