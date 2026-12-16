import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tokens_campo.dart';

/// Estilo visual de [CampoFormularioMarketplace]. Hay uno solo, el vigente:
/// sin caja ni relleno, etiqueta fija sobre el valor y una línea inferior.
enum EstiloCampo {
  /// Ícono opcional a la izquierda, etiqueta flotante y línea inferior.
  limpio,

  /// Rótulo pequeño encima y caja de contorno completo (1 px, radio medio),
  /// con ícono inicial dentro. Es el de las páginas de acceso con ondas.
  contorno,
}

/// Molécula «campo» (el único campo de texto de las dos apps): sin caja ni
/// relleno. [icono] (decorativo) a la izquierda, la etiqueta (siempre visible,
/// flotante sobre el valor; con «(opcional)» si [opcional]) y una línea
/// inferior que empieza donde empieza el texto: acento en foco, `error` con
/// error (el texto dice qué hacer), más tenue si está deshabilitado. Lee
/// `PaletaCampo`, así que funciona en claro y oscuro.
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
    this.prefijo,
    this.prefijoChip = false,
    this.marcador,
    this.cifra = false,
    this.cifraDestacada = false,
    this.estilo = EstiloCampo.limpio,
    this.icono,
    this.maxLength,
    this.sugerencias,
    super.key,
  });

  /// Único estilo vigente (`limpio`).
  final EstiloCampo estilo;

  /// Ícono decorativo que describe el campo.
  final IconData? icono;

  /// Largo máximo; con él el campo muestra el contador («12/500»).
  final int? maxLength;

  /// Sugerencias del teclado; nulo es el comportamiento por defecto
  /// (activas salvo en campos ocultos). Un código no debe guardarse en el
  /// historial del teclado: va en `false`.
  final bool? sugerencias;

  /// Marca la etiqueta con «(opcional)».
  final bool opcional;

  /// Unidad a la derecha del valor («ha», «km»), en el tono secundario.
  final String? sufijo;

  /// Texto fijo antes del valor («+591»), alineado con él; la etiqueta queda
  /// siempre sobre el campo.
  final String? prefijo;

  /// Muestra el [prefijo] como un chip (el «+591» del celular): fondo
  /// elevado y borde redondeado, para que se lea como parte fija del número.
  final bool prefijoChip;

  /// Texto de ejemplo mientras el campo está vacío.
  final String? marcador;

  /// El valor es una cifra: se escribe en mono (hectáreas, kilómetros).
  final bool cifra;

  /// Cifra protagonista (hectáreas, precio): mono con el tamaño y el peso de
  /// un título de sección. Implica [cifra].
  final bool cifraDestacada;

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
    final valor = widget.cifraDestacada
        ? texto.titleLarge?.copyWith(fontFamily: tema.familiaMonoespaciada)
        : widget.cifra
        ? texto.bodyLarge?.copyWith(
            fontFamily: tema.familiaMonoespaciada,
            fontWeight: FontWeight.w500,
          )
        : texto.bodyLarge;
    // Con el texto muy ampliado el sufijo no cabe junto al valor: baja a su
    // propia línea, bajo el valor.
    final sufijoAbajo =
        widget.sufijo != null &&
        MediaQuery.textScalerOf(context).scale(16) > 24;
    UnderlineInputBorder linea(Color color, double ancho) =>
        UnderlineInputBorder(
          borderSide: BorderSide(color: color, width: ancho),
        );
    final etiqueta = widget.opcional
        ? '${widget.etiqueta} ${l10n.uiOpcional}'
        : widget.etiqueta;
    final colorEtiqueta = hayError
        ? paleta.error
        : (_enfocado ? _colorTextoFoco(paleta, tema) : paleta.textoSecundario);
    final sangria = widget.icono == null ? 0.0 : alto - EspaciadoCampo.s;
    final estiloSufijo = (valor ?? const TextStyle()).copyWith(
      color: paleta.textoSecundario,
    );
    final campo = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.icono != null) ...[
          ExcludeSemantics(
            child: SizedBox(
              width: alto - EspaciadoCampo.s,
              height: alto,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Icon(widget.icono, color: colorIcono),
              ),
            ),
          ),
        ],
        Expanded(
          child: Semantics(
            label: etiqueta,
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
              maxLength: widget.maxLength,
              enableSuggestions: widget.sugerencias ?? !widget.obscureText,
              autocorrect: false,
              onChanged: widget.onChanged,
              onFieldSubmitted: widget.onFieldSubmitted,
              cursorColor: foco,
              style: valor?.copyWith(color: paleta.texto),
              decoration: InputDecoration(
                constraints: BoxConstraints(minHeight: alto),
                hintText: widget.marcador,
                hintStyle: texto.bodyLarge?.copyWith(
                  color: paleta.textoSecundario,
                ),
                floatingLabelBehavior: widget.prefijo == null
                    ? null
                    : FloatingLabelBehavior.always,
                prefix: widget.prefijo == null
                    ? null
                    : Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: EspaciadoCampo.s,
                        ),
                        child: widget.prefijoChip
                            ? DecoratedBox(
                                key: const Key('campo-prefijo-chip'),
                                decoration: BoxDecoration(
                                  color: paleta.superficieElevada,
                                  border: Border.all(color: paleta.borde),
                                  borderRadius: BorderRadius.circular(
                                    RadioCampo.media,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: EspaciadoCampo.s,
                                    vertical: EspaciadoCampo.xs / 2,
                                  ),
                                  child: Text(
                                    widget.prefijo!,
                                    style: estiloSufijo.copyWith(
                                      color: paleta.texto,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                            : Text(widget.prefijo!, style: estiloSufijo),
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
                suffix: widget.sufijo == null || sufijoAbajo
                    ? null
                    : Text(widget.sufijo!, style: estiloSufijo),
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
                    : null,
              ),
            ),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(left: sangria),
          child: ExcludeSemantics(
            child: Text(
              etiqueta,
              style: texto.bodyMedium?.copyWith(
                color: colorEtiqueta,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        campo,
        if (sufijoAbajo)
          Padding(
            padding: EdgeInsets.only(left: sangria),
            child: Text(widget.sufijo!, style: estiloSufijo),
          ),
      ],
    );
  }

  Widget _construirContorno(BuildContext context) {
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
    OutlineInputBorder caja(Color color, double ancho) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(RadioCampo.media),
      borderSide: BorderSide(color: color, width: ancho),
    );
    final etiqueta = widget.opcional
        ? '${widget.etiqueta} ${l10n.uiOpcional}'
        : widget.etiqueta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Text(
            etiqueta,
            style: texto.bodyMedium?.copyWith(
              color: hayError ? paleta.error : paleta.texto,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Semantics(
          label: etiqueta,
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
            maxLines: widget.obscureText ? 1 : widget.maxLines,
            enableSuggestions: widget.sugerencias ?? !widget.obscureText,
            autocorrect: false,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onFieldSubmitted,
            cursorColor: foco,
            style: texto.bodyLarge?.copyWith(color: paleta.texto),
            decoration: InputDecoration(
              constraints: BoxConstraints(minHeight: alto),
              hintText: widget.marcador,
              hintStyle: texto.bodyLarge?.copyWith(
                color: paleta.textoSecundario,
              ),
              filled: false,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.l,
                vertical: EspaciadoCampo.m,
              ),
              prefixIcon: widget.icono == null
                  ? null
                  : ExcludeSemantics(
                      child: Icon(widget.icono, color: colorIcono),
                    ),
              border: caja(paleta.bordeFuerte, 1),
              enabledBorder: caja(paleta.bordeFuerte, 1),
              disabledBorder: caja(paleta.borde, 1),
              focusedBorder: caja(foco, tema.bordeFocoCampo),
              errorBorder: caja(paleta.error, 1.5),
              focusedErrorBorder: caja(paleta.error, 2),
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
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => switch (widget.estilo) {
    EstiloCampo.limpio => _construirLimpio(context),
    EstiloCampo.contorno => _construirContorno(context),
  };
}
