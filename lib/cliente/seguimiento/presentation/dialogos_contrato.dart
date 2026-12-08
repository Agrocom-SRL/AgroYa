import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// Pide confirmar «Trabajo terminado». Devuelve `true` si el cliente confirma.
Future<bool> confirmarTrabajoTerminado(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final si = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(l10n.seguimientoConfirmarTerminadoTitulo),
      content: Text(l10n.seguimientoConfirmarTerminadoCuerpo),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.seguimientoVolver),
        ),
        FilledButton(
          key: const ValueKey('confirmar-terminado'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.seguimientoConfirmarTerminadoSi),
        ),
      ],
    ),
  );
  return si ?? false;
}
