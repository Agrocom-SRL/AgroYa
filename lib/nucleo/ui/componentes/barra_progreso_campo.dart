import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../colores_campo.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tokens_campo.dart';

/// Barra de avance de radio píldora, p. ej. litros cargados sobre la
/// capacidad del tanque o hectáreas fumigadas sobre las contratadas.
/// [fraccion] se acota a `[0, 1]` y la barra se desliza hasta el valor nuevo
/// en vez de saltar (con «reducir movimiento», salta).
///
/// En el `piloto` (modo campo) va en track oscuro con relleno verde hoja; en
/// el `cliente`, en el borde de la paleta con relleno en el acento legible.
/// Con [etiqueta] el lector de pantalla la anuncia («Avance: 46,8 ha de 120
/// ha», «39 %»); sin ella es decorativa.
class BarraProgresoCampo extends StatelessWidget {
  const BarraProgresoCampo({
    required this.fraccion,
    this.etiqueta,
    this.alto = altoPorDefecto,
    super.key,
  });

  final double fraccion;

  /// Lo que anuncia el lector de pantalla («46,8 ha de 120 ha»).
  final String? etiqueta;

  final double alto;

  static const double altoPorDefecto = 10;

  @override
  Widget build(BuildContext context) {
    final objetivo = fraccion.clamp(0.0, 1.0);
    final cliente = context.temaCampo.flavor == Flavor.cliente;
    final paleta = context.paleta;
    final fondo = cliente
        ? paleta.borde
        : ColoresCampo.fondoProfundo.withValues(alpha: 0.5);
    final relleno = cliente ? paleta.acentoTexto : ColoresCampo.acentoHoja;
    final barra = ClipRRect(
      borderRadius: BorderRadius.circular(RadioCampo.capsula),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: objetivo),
        duration: MovimientoCampo.duracion(context, MovimientoCampo.media),
        curve: MovimientoCampo.movimiento,
        builder: (context, v, _) => Container(
          height: alto,
          color: fondo,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: v,
            child: Container(color: relleno),
          ),
        ),
      ),
    );
    final texto = etiqueta;
    if (texto == null) return ExcludeSemantics(child: barra);
    return Semantics(
      label: AppLocalizations.of(context).comunAvance(texto),
      value: '${(objetivo * 100).round()} %',
      child: ExcludeSemantics(child: barra),
    );
  }
}
