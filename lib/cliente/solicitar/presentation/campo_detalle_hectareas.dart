import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';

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
    return CampoFormularioMarketplace(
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
      ayuda: l10n.detalleHectareasEjemplo,
    );
  }
}
