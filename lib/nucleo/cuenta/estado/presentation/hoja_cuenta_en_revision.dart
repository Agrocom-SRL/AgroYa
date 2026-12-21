import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// La acción que la cuenta en revisión todavía no puede hacer (ofertar en el
/// operador; ADR 0058): explica que la
/// cuenta está en revisión y lleva al Estado de cuenta. El servidor decide
/// (`puede_ofertar`, `403 cuenta_no_aprobada`); la hoja solo lo muestra.
Future<void> mostrarHojaCuentaEnRevision(
  BuildContext context, {
  required String detalle,
  required VoidCallback alVerEstado,
}) => mostrarHojaInferiorCampo<void>(
  context: context,
  builder: (hoja) {
    final l10n = AppLocalizations.of(hoja);
    return Padding(
      key: const Key('hoja-cuenta-en-revision'),
      padding: const EdgeInsets.all(EspaciadoCampo.m),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.cuentaEnRevisionTitulo,
            style: TipografiaCampo.tituloBloque,
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Text(detalle, style: TipografiaCampo.etiquetaCampo),
          const SizedBox(height: EspaciadoCampo.m),
          BotonPrimarioCampo(
            key: const Key('hoja-cuenta-en-revision-ver-estado'),
            texto: l10n.cuentaVerEstado,
            anchoCompleto: true,
            onPressed: () {
              Navigator.of(hoja).pop();
              alVerEstado();
            },
          ),
        ],
      ),
    );
  },
);
