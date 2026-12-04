import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';

/// Largo del motivo que acepta el servidor al rescindir.
const int motivoRescisionMinimo = 10;
const int motivoRescisionMaximo = 500;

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

/// Pide el motivo de la rescisión (obligatorio, de 10 a 500 caracteres).
/// Devuelve el motivo, o `null` si el cliente se arrepiente.
Future<String?> pedirMotivoRescision(BuildContext context) =>
    showDialog<String>(
      context: context,
      builder: (_) => const _DialogoRescindir(),
    );

class _DialogoRescindir extends StatefulWidget {
  const _DialogoRescindir();

  @override
  State<_DialogoRescindir> createState() => _DialogoRescindirState();
}

class _DialogoRescindirState extends State<_DialogoRescindir> {
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  int get _largo => _motivo.text.trim().length;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final valido = _largo >= motivoRescisionMinimo;
    return AlertDialog(
      title: Text(l10n.seguimientoRescindirTitulo),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.seguimientoRescindirAviso),
            const SizedBox(height: EspaciadoCampo.m),
            TextField(
              key: const ValueKey('motivo-rescision'),
              controller: _motivo,
              autofocus: true,
              minLines: 2,
              maxLines: 4,
              maxLength: motivoRescisionMaximo,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: l10n.seguimientoRescindirMotivo,
                helperText: l10n.seguimientoRescindirMotivoAyuda,
                helperMaxLines: 3,
                errorText: _largo > 0 && !valido
                    ? l10n.seguimientoRescindirMotivoCorto
                    : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.seguimientoVolver),
        ),
        FilledButton(
          key: const ValueKey('confirmar-rescindir'),
          style: FilledButton.styleFrom(
            backgroundColor: paleta.rellenoError,
            foregroundColor: paleta.sobreAcento,
          ),
          onPressed: valido
              ? () => Navigator.of(context).pop(_motivo.text.trim())
              : null,
          child: Text(l10n.seguimientoRescindirConfirmar),
        ),
      ],
    );
  }
}
