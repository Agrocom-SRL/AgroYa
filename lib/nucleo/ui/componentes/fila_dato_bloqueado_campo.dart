import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Dato de la cuenta en solo lectura: etiqueta, valor («Sin registrar» si
/// falta) y, si [bloqueado], un candado con la [nota] que dice por qué no se
/// edita o cómo se cambia. Un solo componente para las dos apps.
class FilaDatoBloqueadoCampo extends StatelessWidget {
  const FilaDatoBloqueadoCampo({
    required this.etiqueta,
    this.valor,
    this.bloqueado = false,
    this.nota,
    super.key,
  });

  final String etiqueta;
  final String? valor;
  final bool bloqueado;
  final String? nota;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final t = AppLocalizations.of(context);
    final vacio = (valor ?? '').trim().isEmpty;
    return Semantics(
      container: true,
      label: [
        etiqueta,
        vacio ? t.datoSinRegistrar : valor!,
        if (bloqueado) t.datoNoEditable,
        ?nota,
      ].join(', '),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                etiqueta,
                style: texto.bodyMedium?.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      vacio ? t.datoSinRegistrar : valor!,
                      style: texto.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: vacio ? paleta.textoSecundario : paleta.texto,
                      ),
                    ),
                  ),
                  if (bloqueado) ...[
                    const SizedBox(width: EspaciadoCampo.s),
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: paleta.textoSecundario,
                    ),
                  ],
                ],
              ),
              if (nota != null) ...[
                const SizedBox(height: EspaciadoCampo.xs),
                Text(
                  nota!,
                  style: texto.bodySmall?.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
