import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Molécula «campo de selección»: el mismo aspecto que
/// `CampoFormularioMarketplace` (etiqueta 14/600 en tono secundario arriba, sin caja ni relleno,
/// línea inferior y 56 de alto mínimo), pero en vez de teclado abre una
/// lista ([onTap], normalmente `mostrarSelectorOpcionesCampo`). Muestra el
/// [valor] elegido o, si no hay, el [marcador] en el tono secundario, con el
/// ícono de desplegar a la derecha. Con [miniatura] (p. ej.
/// `MiniaturaCultivoCampo` de 32) el valor elegido la lleva a su izquierda.
/// Sin [onTap] queda deshabilitado.
class CampoSelectorCampo extends StatelessWidget {
  const CampoSelectorCampo({
    required this.etiqueta,
    required this.onTap,
    this.valor,
    this.marcador,
    this.error,
    this.opcional = false,
    this.miniatura,
    super.key,
  });

  final String etiqueta;
  final String? valor;

  /// Texto cuando todavía no hay [valor] («Elige»).
  final String? marcador;

  /// Error en línea bajo la caja (validación del servidor).
  final String? error;

  /// Marca la etiqueta con «(opcional)».
  final bool opcional;
  final VoidCallback? onTap;

  /// Imagen decorativa del [valor], a su izquierda (solo con valor).
  final Widget? miniatura;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final habilitado = onTap != null;
    // La misma altura que el campo de texto de la app, para que las líneas
    // inferiores queden alineadas cuando van lado a lado.
    final alto = context.temaCampo.flavor == Flavor.cliente
        ? ObjetivoTactilCampo.minimo
        : ObjetivoTactilCampo.guantes;
    final mostrado = valor ?? marcador ?? '';
    final colorBorde = error != null
        ? paleta.error
        : habilitado
        ? paleta.bordeFuerte
        : paleta.borde;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Text.rich(
            TextSpan(
              text: etiqueta,
              children: [
                if (opcional)
                  TextSpan(
                    text: ' ${l10n.uiOpcional}',
                    style: TextStyle(
                      color: paleta.textoSecundario,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            // Mismo estilo que la etiqueta de `CampoFormularioMarketplace`.
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: error != null ? paleta.error : paleta.textoSecundario,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Semantics(
          button: true,
          enabled: habilitado,
          label: [
            etiqueta,
            if (opcional) l10n.uiOpcional,
            if (mostrado.isNotEmpty) mostrado,
            ?error,
          ].join(', '),
          excludeSemantics: true,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: colorBorde,
                      width: error != null ? 1.5 : 1,
                    ),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: alto),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: EspaciadoCampo.s,
                    ),
                    child: Row(
                      children: [
                        if (miniatura != null && valor != null) ...[
                          miniatura!,
                          const SizedBox(width: EspaciadoCampo.s + 2),
                        ],
                        Expanded(
                          child: Text(
                            mostrado,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: valor == null
                                      ? paleta.textoSecundario
                                      : paleta.texto,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ),
                        Icon(
                          Icons.expand_more_rounded,
                          color: paleta.textoSecundario,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            error!,
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
