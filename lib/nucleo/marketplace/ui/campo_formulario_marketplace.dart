import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tokens_campo.dart';

/// Estilo visual de [CampoFormularioMarketplace].
enum EstiloCampo {
  /// Caja con borde: ingreso, registro, recuperación y verificación.
  caja,

  /// Sin caja: ícono a la izquierda, etiqueta flotante sobre el valor y solo
  /// una línea inferior. Es el de las páginas que editan datos del perfil.
  limpio,
}

/// Molécula «campo»: etiqueta visible arriba (14/700, con «(opcional)» en el
/// tono secundario si [opcional]), caja de superficie con borde de la paleta
/// activa, foco en el acento (grosor de `TemaCampo.bordeFocoCampo`: 1,5 en el
/// cliente) y error en línea. A diferencia de `CampoTextoCampo` (modo
/// campo fijo), lee `PaletaCampo` y funciona en claro y oscuro.
///
/// Con [estilo] `limpio` el campo no lleva caja: [icono] (decorativo) a la
/// izquierda, la etiqueta flotante sobre el valor y una línea inferior que
/// empieza donde empieza el texto (acento en foco, `error` con error).
///
/// Con [obscureText] agrega el control para ver u ocultar lo escrito.
/// [errorServidor] muestra un error que no viene del validador local (por
/// ejemplo un `422` por campo) sin pasar por `Form.validate`.
class CampoFormularioMarketplace extends StatefulWidget {
  const CampoFormularioMarketplace({
    required this.etiqueta,
    this.controller,
    this.validator,
    this.errorServidor,
    this.ayuda,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.inputFormatters,
    this.obscureText = false,
    this.enabled = true,
    this.minLines,
    this.maxLines = 1,
    this.onChanged,
    this.onFieldSubmitted,
    this.opcional = false,
    this.sufijo,
    this.marcador,
    this.cifra = false,
    this.estilo = EstiloCampo.caja,
    this.icono,
    super.key,
  });

  /// Caja (por defecto) o línea inferior sin caja.
  final EstiloCampo estilo;

  /// Ícono que describe el campo; solo lo usa el estilo `limpio`.
  final IconData? icono;

  /// Marca la etiqueta con «(opcional)».
  final bool opcional;

  /// Unidad a la derecha del valor («ha», «km»), en el tono secundario.
  final String? sufijo;

  /// Texto de ejemplo mientras el campo está vacío.
  final String? marcador;

  /// El valor es una cifra: se escribe en mono (hectáreas, kilómetros).
  final bool cifra;

  final String etiqueta;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final String? errorServidor;
  final String? ayuda;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final bool enabled;

  /// Para campos de texto largo (un motivo): alto mínimo y máximo en líneas.
  final int? minLines;
  final int? maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  /// Radio del campo cuando el tema no trae `TemaCampo` (sistema visual,
  /// §4).
  static const double radio = 14;

  @override
  State<CampoFormularioMarketplace> createState() =>
      _CampoFormularioMarketplaceState();
}

class _CampoFormularioMarketplaceState
    extends State<CampoFormularioMarketplace> {
  late bool _oculto = widget.obscureText;
  final _foco = FocusNode();
  bool _enfocado = false;
  bool _errorLocal = false;

  @override
  void initState() {
    super.initState();
    _foco.addListener(_alCambiarFoco);
  }

  void _alCambiarFoco() {
    if (_enfocado != _foco.hasFocus) {
      setState(() => _enfocado = _foco.hasFocus);
    }
  }

  @override
  void dispose() {
    _foco
      ..removeListener(_alCambiarFoco)
      ..dispose();
    super.dispose();
  }

  /// Avisa al ícono (que vive fuera del `InputDecorator`) si hay error local.
  String? _validar(String? valor) {
    final error = widget.validator?.call(valor);
    final hay = error != null;
    if (hay != _errorLocal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _errorLocal = hay);
      });
    }
    return error;
  }

  /// Color del foco: línea o borde, cursor y manijas. En las páginas de
  /// edición del perfil ([TemaCampo.focoAmbar]) es el ámbar de
  /// `PaletaCampo.focoAmbar` (≥ 3:1 sobre el fondo); en el resto, el acento.
  Color _colorFoco(PaletaCampo paleta, TemaCampo tema) =>
      tema.focoAmbar ? paleta.focoAmbar : paleta.acentoTexto;

  /// Color de la etiqueta y del ícono con foco: son texto, piden 4,5:1, así
  /// que con el foco ámbar usan el ámbar de advertencia de la paleta
  /// (`alerta`) y no el de la línea.
  Color _colorTextoFoco(PaletaCampo paleta, TemaCampo tema) =>
      tema.focoAmbar ? paleta.alerta : paleta.acentoTexto;

  Widget _construirLimpio(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final tema = context.temaCampo;
    final alto = tema.flavor == Flavor.cliente
        ? ObjetivoTactilCampo.minimo
        : ObjetivoTactilCampo.guantes;
    final hayError = _errorLocal || widget.errorServidor != null;
    final foco = _colorFoco(paleta, tema);
    final colorIcono = hayError
        ? paleta.error
        : (_enfocado ? _colorTextoFoco(paleta, tema) : paleta.textoSecundario);
    final valor = widget.cifra
        ? texto.bodyLarge?.copyWith(
            fontFamily: tema.familiaMonoespaciada,
            fontWeight: FontWeight.w500,
          )
        : texto.bodyLarge;
    UnderlineInputBorder linea(Color color, double ancho) =>
        UnderlineInputBorder(
          borderSide: BorderSide(color: color, width: ancho),
        );
    final etiqueta = widget.opcional
        ? '${widget.etiqueta} ${l10n.uiOpcional}'
        : widget.etiqueta;
    final estiloEtiqueta = WidgetStateTextStyle.resolveWith((estados) {
      final color = estados.contains(WidgetState.error)
          ? paleta.error
          : (estados.contains(WidgetState.focused)
                ? _colorTextoFoco(paleta, tema)
                : paleta.textoSecundario);
      return (texto.bodyLarge ?? const TextStyle()).copyWith(color: color);
    });
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.icono != null) ...[
          ExcludeSemantics(
            child: SizedBox(
              width: alto - EspaciadoCampo.s,
              height: alto + EspaciadoCampo.s,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Icon(widget.icono, color: colorIcono),
              ),
            ),
          ),
        ],
        Expanded(
          child: TextFormField(
            controller: widget.controller,
            focusNode: _foco,
            validator: _validar,
            enabled: widget.enabled,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            autofillHints: widget.autofillHints,
            inputFormatters: widget.inputFormatters,
            obscureText: _oculto,
            minLines: widget.obscureText ? 1 : widget.minLines,
            maxLines: widget.obscureText ? 1 : widget.maxLines,
            enableSuggestions: !widget.obscureText,
            autocorrect: false,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onFieldSubmitted,
            cursorColor: foco,
            style: valor?.copyWith(color: paleta.texto),
            decoration: InputDecoration(
              constraints: BoxConstraints(minHeight: alto + EspaciadoCampo.s),
              label: Text(etiqueta, maxLines: 2),
              labelStyle: estiloEtiqueta,
              floatingLabelStyle: estiloEtiqueta,
              hintText: widget.marcador,
              hintStyle: texto.bodyLarge?.copyWith(
                color: paleta.textoSecundario,
              ),
              filled: false,
              contentPadding: const EdgeInsets.symmetric(
                vertical: EspaciadoCampo.s,
              ),
              border: linea(paleta.bordeFuerte, 1),
              enabledBorder: linea(paleta.bordeFuerte, 1),
              disabledBorder: linea(paleta.borde, 1),
              focusedBorder: linea(foco, tema.bordeFocoCampo),
              errorBorder: linea(paleta.error, 1.5),
              focusedErrorBorder: linea(paleta.error, 2),
              errorText: widget.errorServidor,
              errorMaxLines: 3,
              errorStyle: texto.bodyMedium?.copyWith(
                color: paleta.error,
                fontWeight: FontWeight.w600,
              ),
              helperText: widget.ayuda,
              helperMaxLines: 3,
              helperStyle: texto.bodyMedium?.copyWith(
                color: paleta.textoSecundario,
              ),
              suffixIconConstraints: widget.sufijo == null
                  ? null
                  : const BoxConstraints(),
              suffixIcon: widget.obscureText
                  ? IconButton(
                      tooltip: _oculto
                          ? l10n.uiMostrarContrasena
                          : l10n.uiOcultarContrasena,
                      onPressed: () => setState(() => _oculto = !_oculto),
                      icon: Icon(
                        _oculto
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: paleta.textoSecundario,
                      ),
                    )
                  : widget.sufijo == null
                  ? null
                  : Text(
                      widget.sufijo!,
                      style: valor?.copyWith(color: paleta.textoSecundario),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.estilo == EstiloCampo.limpio) return _construirLimpio(context);
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;

    final tema = context.temaCampo;
    final foco = _colorFoco(paleta, tema);
    // Una cifra va en mono (16/500), como el resto de cifras de negocio.
    final valor = widget.cifra
        ? texto.bodyLarge?.copyWith(
            fontFamily: tema.familiaMonoespaciada,
            fontWeight: FontWeight.w500,
          )
        : texto.bodyLarge;
    OutlineInputBorder borde(Color color, [double ancho = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(tema.radioCampoFormulario),
          borderSide: BorderSide(color: color, width: ancho),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Text.rich(
            TextSpan(
              text: widget.etiqueta,
              children: [
                if (widget.opcional)
                  TextSpan(
                    text: ' ${l10n.uiOpcional}',
                    style: TextStyle(
                      color: paleta.textoSecundario,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            style: texto.bodyMedium?.copyWith(
              color: paleta.texto,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Semantics(
          label: widget.opcional
              ? '${widget.etiqueta} ${l10n.uiOpcional}'
              : widget.etiqueta,
          child: TextFormField(
            controller: widget.controller,
            validator: widget.validator,
            enabled: widget.enabled,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            autofillHints: widget.autofillHints,
            inputFormatters: widget.inputFormatters,
            obscureText: _oculto,
            minLines: widget.obscureText ? 1 : widget.minLines,
            maxLines: widget.obscureText ? 1 : widget.maxLines,
            enableSuggestions: !widget.obscureText,
            autocorrect: false,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onFieldSubmitted,
            cursorColor: foco,
            style: valor?.copyWith(color: paleta.texto),
            decoration: InputDecoration(
              hintText: widget.marcador,
              hintStyle: texto.bodyLarge?.copyWith(
                color: paleta.textoSecundario,
              ),
              // La unidad se ve siempre, también con el campo vacío.
              suffixIconConstraints: widget.sufijo == null
                  ? null
                  : const BoxConstraints(),
              filled: true,
              fillColor: paleta.superficie,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.l,
                vertical: EspaciadoCampo.l,
              ),
              border: borde(paleta.bordeFuerte),
              enabledBorder: borde(paleta.bordeFuerte),
              disabledBorder: borde(paleta.borde),
              focusedBorder: borde(foco, tema.bordeFocoCampo),
              errorBorder: borde(paleta.error, 1.5),
              focusedErrorBorder: borde(paleta.error, 2),
              errorText: widget.errorServidor,
              errorMaxLines: 3,
              errorStyle: texto.bodyMedium?.copyWith(
                color: paleta.error,
                fontWeight: FontWeight.w600,
              ),
              helperText: widget.ayuda,
              helperMaxLines: 3,
              helperStyle: texto.bodyMedium?.copyWith(
                color: paleta.textoSecundario,
              ),
              suffixIcon: widget.obscureText
                  ? IconButton(
                      tooltip: _oculto
                          ? l10n.uiMostrarContrasena
                          : l10n.uiOcultarContrasena,
                      onPressed: () => setState(() => _oculto = !_oculto),
                      icon: Icon(
                        _oculto
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: paleta.textoSecundario,
                      ),
                    )
                  : widget.sufijo == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(right: EspaciadoCampo.l),
                      child: Text(
                        widget.sufijo!,
                        style: valor?.copyWith(color: paleta.textoSecundario),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
