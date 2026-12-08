import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import 'formato_marketplace.dart';

/// Arma el texto inicial del chat cuando se pregunta por el precio de una
/// oferta: el precio por hectárea y, si la hay, la nota «¿Por qué este
/// precio?» de quien lo propuso. La API de mensajes no admite una cita
/// estructurada, así que la cita es solo texto que la persona puede editar
/// antes de enviar; se deja una línea en blanco para escribir la pregunta.
class CitaDeOferta {
  const CitaDeOferta._();

  static String texto(
    AppLocalizations l10n, {
    required Decimal precioHa,
    String? justificacion,
  }) {
    final motivo = justificacion?.trim();
    return [
      l10n.citaOfertaPrecio(FormatoMarketplace.bs(precioHa)),
      if (motivo != null && motivo.isNotEmpty) l10n.citaOfertaMotivo(motivo),
      '\n',
    ].join('\n');
  }
}

/// «Preguntar por este precio»: acción secundaria de una oferta o
/// contraoferta que abre el chat de la negociación con la oferta citada.
///
/// Quien lo pone decide si mostrarlo: solo aparece cuando el servidor dice
/// que se puede conversar (la negociación está «En conversación»). Aquí no
/// hay reglas de cupo ni de cola.
class BotonPreguntarPrecio extends StatelessWidget {
  const BotonPreguntarPrecio({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BotonSecundarioCampo(
      texto: l10n.preguntarPrecio,
      icono: Icons.forum_outlined,
      anchoCompleto: true,
      onPressed: onPressed,
    );
  }
}
