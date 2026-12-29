import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// Lo que el cliente escribió al publicar, destacado para que el operador lo
/// lea antes de ofertar y de trabajar: igual en la solicitud abierta, en la
/// negociación y en el trabajo (ADR 0061).
class ObservacionesCliente extends StatelessWidget {
  const ObservacionesCliente(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Container(
      key: const ValueKey('observaciones-cliente'),
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      decoration: BoxDecoration(
        color: paleta.acentoContenedor,
        borderRadius: BorderRadius.circular(RadioCampo.media),
      ),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.sticky_note_2_outlined,
              size: 22,
              color: paleta.sobreAcentoContenedor,
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).detalleObservacionesCliente,
                    style: EscalaPaginaCampo.rotuloGrupo(
                      context,
                    ).copyWith(color: paleta.sobreAcentoContenedor),
                  ),
                  const SizedBox(height: EspaciadoCampo.xs),
                  Text(
                    texto,
                    style: TipografiaCampo.cuerpo.copyWith(
                      color: paleta.sobreAcentoContenedor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// El detalle que dio el cliente de sus hectáreas (lotes, caminos), para
/// decidir el precio y ubicarse.
class DetalleHectareas extends StatelessWidget {
  const DetalleHectareas(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => TarjetaPaginaCampo(
    key: const ValueKey('detalle-hectareas'),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppLocalizations.of(context).detalleHectareasRotulo,
            style: EscalaPaginaCampo.rotuloGrupo(context),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(texto, style: EscalaPaginaCampo.cuerpo(context)),
        ],
      ),
    ),
  );
}
