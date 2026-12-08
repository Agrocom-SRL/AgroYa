import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../dominio/estado_cola_oferta.dart';
import 'chip_estado_marketplace.dart';

export '../dominio/estado_cola_oferta.dart';

/// Átomo «estado de la oferta en la cola»: una pastilla con ícono y texto
/// («Tu oferta está en cola», «El cliente la está viendo», «En
/// conversación»). No decide nada: muestra el estado que llega del
/// servidor (la app no replica cupo, prioridad ni cola).
class PastillaColaOferta extends StatelessWidget {
  const PastillaColaOferta({required this.estado, super.key});

  final EstadoColaOferta estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (texto, icono, tono) = switch (estado) {
      EstadoColaOferta.enCola => (
        l10n.operadorColaEnCola,
        Icons.hourglass_top_rounded,
        TonoEstado.neutro,
      ),
      EstadoColaOferta.laEstaViendo => (
        l10n.operadorColaViendo,
        Icons.visibility_outlined,
        TonoEstado.info,
      ),
      EstadoColaOferta.enConversacion => (
        l10n.operadorColaConversacion,
        Icons.forum_outlined,
        TonoEstado.exito,
      ),
    };
    return ChipEstadoMarketplace(etiqueta: texto, tono: tono, icono: icono);
  }
}
