import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../justificacion_precio.dart';

/// Campo opcional «Justificación del precio»: hasta 500 caracteres, con
/// contador, sin saltos de línea. Cada parte escribe el suyo y la contraparte
/// lo lee junto a la oferta.
///
/// La etiqueta va dentro del campo si entra en una línea. Con la letra grande
/// no entra (Material la cortaría con «…»): pasa encima del campo, completa y
/// en las líneas que pida, como en `CampoFormularioMarketplace`.
class CampoJustificacionPrecio extends StatefulWidget {
  const CampoJustificacionPrecio({
    required this.controller,
    this.onChanged,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  State<CampoJustificacionPrecio> createState() =>
      _CampoJustificacionPrecioState();
}

class _CampoJustificacionPrecioState extends State<CampoJustificacionPrecio> {
  /// Lo que ocupa el ícono a la izquierda del texto: 24 más su separación.
  static const double _sangria = 24 + EspaciadoCampo.l;

  final _foco = FocusNode();

  @override
  void dispose() {
    _foco.dispose();
    super.dispose();
  }

  bool _entraEnUnaLinea(BuildContext context, String etiqueta, double ancho) {
    final medida = TextPainter(
      text: TextSpan(
        text: etiqueta,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final entra = medida.width <= ancho;
    medida.dispose();
    return entra;
  }

  @override
  Widget build(BuildContext context) {
    final etiqueta = AppLocalizations.of(context).precioJustificacionEtiqueta;
    final paleta = context.paleta;
    return LayoutBuilder(
      builder: (context, c) {
        final encima = !_entraEnUnaLinea(
          context,
          etiqueta,
          c.maxWidth - _sangria,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (encima)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: _sangria),
                child: ExcludeSemantics(
                  child: ListenableBuilder(
                    listenable: _foco,
                    builder: (context, _) => Text(
                      etiqueta,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: _foco.hasFocus
                            ? paleta.acentoTexto
                            : paleta.textoSecundario,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            // Con clave: si la etiqueta cambia de sitio (al girar el
            // teléfono), el campo conserva el foco y el cursor.
            Semantics(
              key: const ValueKey('justificacion-semantica'),
              label: encima ? etiqueta : null,
              child: _campo(context, encima ? null : etiqueta),
            ),
          ],
        );
      },
    );
  }

  /// El campo; [etiqueta] nula cuando ya va encima.
  Widget _campo(BuildContext context, String? etiqueta) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, valor, _) {
        final usados = valor.text.length;
        return TextField(
          key: const ValueKey('campo-justificacion-precio'),
          controller: widget.controller,
          focusNode: _foco,
          enabled: widget.enabled,
          onChanged: widget.onChanged,
          minLines: 2,
          maxLines: 4,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [
            FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
            LengthLimitingTextInputFormatter(JustificacionPrecio.maximo),
          ],
          decoration: InputDecoration(
            // `icon` queda a la altura de la primera línea; `prefixIcon` se
            // centraría en el campo de varias líneas.
            icon: ExcludeSemantics(
              child: Icon(
                Icons.sticky_note_2_outlined,
                color: paleta.textoSecundario,
              ),
            ),
            labelText: etiqueta,
            helperText: l10n.precioJustificacionAyuda,
            helperMaxLines: 5,
            alignLabelWithHint: true,
            counter: Padding(
              padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
              child: Semantics(
                label: l10n.precioJustificacionContador(
                  usados,
                  JustificacionPrecio.maximo,
                ),
                excludeSemantics: true,
                child: Text(
                  l10n.precioJustificacionContador(
                    usados,
                    JustificacionPrecio.maximo,
                  ),
                  style: texto.bodySmall?.copyWith(
                    color: usados >= JustificacionPrecio.maximo
                        ? paleta.error
                        : paleta.textoSecundario,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
