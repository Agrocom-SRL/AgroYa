import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';

/// La solicitud ya no está en el mercado (404) y tampoco es un trabajo del
/// proveedor: se dice con claridad y se ofrece volver.
class EstadoYaNoDisponible extends StatelessWidget {
  const EstadoYaNoDisponible({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Con texto al 200 % el estado se desplaza para no cortar la salida.
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: context.insetInferior),
      child: EstadoVacioMarketplace(
        key: const ValueKey('negociacion-ya-no-disponible'),
        icono: Icons.event_busy_rounded,
        titulo: l10n.proveedorNegociacionYaNoDisponible,
        detalle: l10n.proveedorNegociacionYaNoDisponibleDetalle,
        etiquetaAccion: l10n.proveedorNegociacionVolver,
        alAccion: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
