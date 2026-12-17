import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Dato de la cuenta en solo lectura: ícono, etiqueta y valor («Sin
/// registrar» si falta), sin notas ni candados. Con [alToque] la fila se toca
/// y lleva a cambiarlo. Un solo componente para las dos apps.
class FilaDatoCampo extends StatelessWidget {
  const FilaDatoCampo({
    required this.etiqueta,
    required this.icono,
    this.valor,
    this.alToque,
    super.key,
  });

  final String etiqueta;
  final IconData icono;
  final String? valor;
  final VoidCallback? alToque;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final t = AppLocalizations.of(context);
    final vacio = (valor ?? '').trim().isEmpty;
    final contenido = Padding(
      padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.m),
      child: Row(
        children: [
          Icon(icono, size: 24, color: paleta.textoSecundario),
          const SizedBox(width: EspaciadoCampo.m),
          Expanded(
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
                Text(
                  vacio ? t.datoSinRegistrar : valor!,
                  style: texto.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: vacio ? paleta.textoSecundario : paleta.texto,
                  ),
                ),
              ],
            ),
          ),
          if (alToque != null) ...[
            const SizedBox(width: EspaciadoCampo.s),
            Icon(Icons.chevron_right_rounded, color: paleta.textoSecundario),
          ],
        ],
      ),
    );
    return Semantics(
      container: true,
      button: alToque != null,
      label: '$etiqueta, ${vacio ? t.datoSinRegistrar : valor!}',
      child: ExcludeSemantics(
        child: alToque == null
            ? contenido
            : InkWell(onTap: alToque, child: contenido),
      ),
    );
  }
}
