import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tokens_campo.dart';

/// Deja solo los dígitos del código. Si se pega un texto completo (el SMS o el
/// correo: «Tu código de AgroYa es 123 456»), toma el primer grupo de 6
/// dígitos, aunque venga separado por un espacio o un guion (ADR 0049).
class FormatoCodigoPegado extends TextInputFormatter {
  const FormatoCodigoPegado({this.largo = 6});

  final int largo;

  static final _grupo = RegExp(r'(?<!\d)\d{3}[\s\-]?\d{3}(?!\d)');

  /// El código que contiene [texto], o sus dígitos si no hay un grupo de 6.
  static String extraer(String texto) {
    final m = _grupo.firstMatch(texto);
    if (m != null) return m.group(0)!.replaceAll(RegExp(r'\D'), '');
    return texto.replaceAll(RegExp(r'\D'), '');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digitos = extraer(newValue.text);
    if (digitos.length > largo) digitos = digitos.substring(0, largo);
    if (digitos == newValue.text) return newValue;
    return TextEditingValue(
      text: digitos,
      selection: TextSelection.collapsed(offset: digitos.length),
    );
  }
}

/// Molécula «código en casillas»: una casilla por dígito para el código de
/// verificación (ADR 0045). Las dos apps la usan en todas las pantallas que
/// piden un código.
///
/// Por debajo hay un solo campo de texto invisible que recibe el teclado
/// numérico, el pegado, el autocompletado del sistema (`oneTimeCode`), la
/// tecla de retroceso y Supr; las casillas lo dibujan. El código vive solo en
/// el [controller] de la pantalla: nada se guarda ni se registra.
///
/// Tocar una casilla con dígito la selecciona para reemplazarlo; con la
/// casilla vacía, retroceso borra el dígito anterior y el foco vuelve a esa
/// casilla. [errorTexto] se muestra debajo (el mensaje del servidor).
class CampoCodigoSeisCasillas extends StatefulWidget {
  const CampoCodigoSeisCasillas({
    required this.controller,
    this.largo = 6,
    this.enabled = true,
    this.errorTexto,
    this.onChanged,
    this.onCompleto,
    this.autofocus = false,
    this.etiqueta,
    super.key,
  });

  final TextEditingController controller;

  /// Cantidad de casillas (el servidor envía 6 dígitos).
  final int largo;
  final bool enabled;

  /// Mensaje bajo las casillas; con él se pintan en tono de error.
  final String? errorTexto;
  final ValueChanged<String>? onChanged;

  /// Se llama al llenar la última casilla, con el código completo.
  final ValueChanged<String>? onCompleto;
  final bool autofocus;

  /// Etiqueta semántica del grupo; por defecto «Código de 6 dígitos».
  final String? etiqueta;

  @override
  State<CampoCodigoSeisCasillas> createState() =>
      _CampoCodigoSeisCasillasState();
}

class _CampoCodigoSeisCasillasState extends State<CampoCodigoSeisCasillas> {
  final _foco = FocusNode();
  bool _completoAvisado = false;

  TextEditingController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_alCambiarTexto);
    _foco.addListener(_redibujar);
    _completoAvisado = _c.text.length >= widget.largo;
  }

  @override
  void didUpdateWidget(CampoCodigoSeisCasillas anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.controller != widget.controller) {
      anterior.controller.removeListener(_alCambiarTexto);
      widget.controller.addListener(_alCambiarTexto);
    }
  }

  @override
  void dispose() {
    _c.removeListener(_alCambiarTexto);
    _foco
      ..removeListener(_redibujar)
      ..dispose();
    super.dispose();
  }

  void _redibujar() {
    if (mounted) setState(() {});
  }

  void _alCambiarTexto() {
    if (mounted) setState(() {});
  }

  void _alEscribir(String texto) {
    widget.onChanged?.call(texto);
    final lleno = texto.length >= widget.largo;
    if (lleno && !_completoAvisado) widget.onCompleto?.call(texto);
    _completoAvisado = lleno;
  }

  /// Casilla activa: la del cursor, o la primera de la selección.
  int _activa() {
    final sel = _c.selection;
    final base = sel.isValid ? sel.start : _c.text.length;
    return base.clamp(0, widget.largo - 1);
  }

  void _tocar(int indice) {
    if (!widget.enabled) return;
    final largo = _c.text.length;
    _c.selection = indice < largo
        ? TextSelection(baseOffset: indice, extentOffset: indice + 1)
        : TextSelection.collapsed(offset: largo);
    _foco.requestFocus();
  }

  Future<void> _pegar() async {
    if (!widget.enabled) return;
    final datos = await Clipboard.getData(Clipboard.kTextPlain);
    final codigo = FormatoCodigoPegado.extraer(datos?.text ?? '');
    if (codigo.isEmpty || !mounted) return;
    final recortado = codigo.length > widget.largo
        ? codigo.substring(0, widget.largo)
        : codigo;
    _c.value = TextEditingValue(
      text: recortado,
      selection: TextSelection.collapsed(offset: recortado.length),
    );
    _alEscribir(recortado);
    _foco.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tema = context.temaCampo;
    final texto = Theme.of(context).textTheme;
    final escala = MediaQuery.textScalerOf(context);
    final codigo = _c.text;
    final hayError = widget.errorTexto != null;
    final enfocado = _foco.hasFocus && widget.enabled;
    final activa = _activa();
    final minimo = tema.flavor == Flavor.cliente
        ? ObjetivoTactilCampo.minimo
        : ObjetivoTactilCampo.guantes;
    final estilo = (texto.titleLarge ?? const TextStyle()).copyWith(
      fontFamily: tema.familiaMonoespaciada,
      fontWeight: FontWeight.w600,
      color: widget.enabled ? paleta.texto : paleta.textoSecundario,
    );
    final alto = [
      minimo,
      escala.scale(estilo.fontSize ?? 22) * 1.4 + EspaciadoCampo.m,
    ].reduce((a, b) => a > b ? a : b);
    final colorFoco = tema.focoAmbar ? paleta.focoAmbar : paleta.acentoTexto;
    final etiqueta = widget.etiqueta ?? l10n.codigoCelularCampoSemantica;

    return Semantics(
      container: true,
      label: etiqueta,
      value: codigo.split('').join(' '),
      liveRegion: hayError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, caja) {
              final ranura = (caja.maxWidth / widget.largo).clamp(
                0.0,
                ObjetivoTactilCampo.campo,
              );
              // A ancho pequeño se reduce el espacio entre casillas, no el
              // objetivo táctil: cada casilla toca por toda su ranura.
              final hueco = ranura < minimo + EspaciadoCampo.s
                  ? EspaciadoCampo.xs
                  : EspaciadoCampo.s;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: 0,
                          child: TextField(
                            key: const Key('campo-codigo-oculto'),
                            controller: _c,
                            focusNode: _foco,
                            enabled: widget.enabled,
                            autofocus: widget.autofocus,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            enableSuggestions: false,
                            autocorrect: false,
                            showCursor: false,
                            enableInteractiveSelection: true,
                            maxLength: widget.largo,
                            buildCounter:
                                (
                                  _, {
                                  required currentLength,
                                  required isFocused,
                                  maxLength,
                                }) => null,
                            inputFormatters: [
                              FormatoCodigoPegado(largo: widget.largo),
                            ],
                            onChanged: _alEscribir,
                            decoration: const InputDecoration.collapsed(
                              hintText: null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < widget.largo; i++)
                        SizedBox(
                          width: ranura,
                          child: _Casilla(
                            indice: i,
                            total: widget.largo,
                            digito: i < codigo.length ? codigo[i] : '',
                            alto: alto,
                            hueco: hueco,
                            estilo: estilo,
                            activa: enfocado && i == activa,
                            error: hayError,
                            habilitada: widget.enabled,
                            colorFoco: colorFoco,
                            alToque: () => _tocar(i),
                            alPegar: _pegar,
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
          if (hayError) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              widget.errorTexto!,
              key: const Key('codigo-error'),
              style: texto.bodySmall?.copyWith(color: paleta.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _Casilla extends StatelessWidget {
  const _Casilla({
    required this.indice,
    required this.total,
    required this.digito,
    required this.alto,
    required this.hueco,
    required this.estilo,
    required this.activa,
    required this.error,
    required this.habilitada,
    required this.colorFoco,
    required this.alToque,
    required this.alPegar,
  });

  final int indice;
  final int total;
  final String digito;
  final double alto;
  final double hueco;
  final TextStyle estilo;
  final bool activa;
  final bool error;
  final bool habilitada;
  final Color colorFoco;
  final VoidCallback alToque;
  final VoidCallback alPegar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final color = error
        ? paleta.error
        : activa
        ? colorFoco
        : habilitada
        ? paleta.bordeFuerte
        : paleta.borde;
    return Semantics(
      label: l10n.codigoCasillaSemantica(indice + 1, total),
      value: digito,
      textField: true,
      focused: activa,
      enabled: habilitada,
      onTap: habilitada ? alToque : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alToque,
        onLongPress: alPegar,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hueco / 2),
          child: AnimatedContainer(
            duration: MovimientoCampo.duracion(context, MovimientoCampo.toque),
            height: alto,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: habilitada ? paleta.superficie : paleta.superficie2,
              borderRadius: BorderRadius.circular(RadioCampo.cuadro),
              border: Border.all(color: color, width: activa || error ? 2 : 1),
            ),
            child: Text(digito, style: estilo, maxLines: 1),
          ),
        ),
      ),
    );
  }
}
