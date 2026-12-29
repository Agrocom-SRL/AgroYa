import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';

/// «Detalle de tus hectáreas»: opcional, crece con lo que se escribe. Igual al
/// publicar y al editar.
class CampoDetalleHectareas extends StatelessWidget {
  const CampoDetalleHectareas({
    required this.controller,
    this.onChanged,
    this.enabled = true,
    super.key,
  });

  static const maximo = 500;

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CampoFormularioMarketplace(
          etiqueta: l10n.detalleHectareasCampo,
          opcional: true,
          enabled: enabled,
          controller: controller,
          onChanged: onChanged,
          minLines: 3,
          maxLines: null,
          maxLength: maximo,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
        ),
        // En su propia línea: junto al contador no se lee con texto grande.
        const SizedBox(height: EspaciadoCampo.xs),
        Text(
          l10n.detalleHectareasEjemplo,
          style: EscalaPaginaCampo.secundario(context),
        ),
      ],
    );
  }
}
