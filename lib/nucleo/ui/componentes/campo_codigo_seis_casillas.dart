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

/// Marca de una casilla vacía dentro del campo oculto. Nunca sale de él: el
/// controlador de la pantalla solo recibe dígitos.
const _hueco = ' ';

/// Edición por posición del campo oculto: escribir sustituye el dígito de la
/// casilla activa y borrar la deja vacía sin correr las demás.
class _FormatoPorCasillas extends TextInputFormatter {
  const _FormatoPorCasillas(this.largo, this.alInsertar);

  final int largo;

  /// Avisa si el cambio metió varios dígitos de una vez (pegado o
  /// autocompletado) y no una tecla.
  final ValueChanged<bool> alInsertar;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final antes = oldValue.text;
    final despues = newValue.text;
    if (antes == despues) return newValue;
    alInsertar(false);
    final sel = oldValue.selection;
    final inicio = sel.isValid ? sel.start : antes.length;
    final fin = sel.isValid ? sel.end : antes.length;

    // Retroceso o Supr: desaparece exactamente un carácter.
    if (despues.length == antes.length - 1) {
      final candidatos = [newValue.selection.start, inicio, antes.length - 1];
      for (final p in candidatos) {
        if (p < 0 || p >= antes.length) continue;
        if (antes.replaceRange(p, p + 1, '') != despues) continue;
        // En una casilla vacía, pasa a la anterior y la vacía.
        final i = antes[p] == _hueco && p > 0 ? p - 1 : p;
        return _valor(antes.replaceRange(i, i + 1, _hueco), i);
      }
    }

    // Texto escrito sobre la selección: sustituye desde la casilla activa.
    final cola = antes.substring(fin);
    if (despues.length >= inicio + cola.length &&
        despues.startsWith(antes.substring(0, inicio)) &&
        despues.endsWith(cola)) {
      final nuevo = despues.substring(inicio, despues.length - cola.length);
      final digitos = FormatoCodigoPegado.extraer(nuevo);
      alInsertar(digitos.length > 1);
      if (digitos.length < largo) {
        if (digitos.isEmpty && nuevo.isNotEmpty) return oldValue;
        final casillas = antes.padRight(largo, _hueco).split('');
        var i = inicio;
        for (final d in digitos.split('')) {
          if (i < largo) casillas[i++] = d;
        }
        return _valor(casillas.join(), i);
      }
      return _completo(digitos);
    }

    // Pegado o autocompletado: reemplaza todo.
    alInsertar(true);
    return _completo(FormatoCodigoPegado.extraer(despues));
  }

  TextEditingValue _completo(String digitos) {
    final texto = digitos.length > largo
        ? digitos.substring(0, largo)
        : digitos;
    return _valor(texto, texto.length);
  }

  TextEditingValue _valor(String casillas, int cursor) {
    final texto = casillas.trimRight();
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: cursor.clamp(0, texto.length)),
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
/// Cada casilla se edita por separado: tocar una con dígito la selecciona para
/// reemplazarlo y retroceso la vacía sin mover las demás; con la casilla
/// vacía, retroceso pasa a la anterior y la vacía. El [controller] solo lleva
/// dígitos (con un hueco en el medio tiene menos de [largo]). Tocar cualquier
/// casilla abre el teclado aunque el campo ya tuviera el foco, y al volver a
/// habilitarse recupera foco y teclado. [errorTexto] se muestra debajo (el mensaje del servidor).
class CampoCodigoSeisCasillas extends StatefulWidget {
  const CampoCodigoSeisCasillas({
    required this.controller,
    this.largo = 6,
    this.enabled = true,
    this.errorTexto,
    this.onChanged,
    this.onCompleto,
    this.onPegado,
    this.onListo,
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

  /// Se llama, después de [onChanged], cuando un pegado o el autocompletado
  /// deja el código completo.
  final ValueChanged<String>? onPegado;

  /// La acción «Listo» del teclado.
  final VoidCallback? onListo;
  final bool autofocus;

  /// Etiqueta semántica del grupo; por defecto «Código de 6 dígitos».
  final String? etiqueta;

  @override
  State<CampoCodigoSeisCasillas> createState() =>
      _CampoCodigoSeisCasillasState();
}

class _CampoCodigoSeisCasillasState extends State<CampoCodigoSeisCasillas> {
  final _foco = FocusNode();
  final _llaveCampo = GlobalKey();
  final _interno = TextEditingController();
  bool _completoAvisado = false;
  bool _sincronizando = false;
  bool _enBloque = false;

  TextEditingController get _c => widget.controller;

  /// Solo los dígitos de las casillas, sin huecos.
  String get _digitos => _interno.text.replaceAll(_hueco, '');

  @override
  void initState() {
    super.initState();
    _alCambiarExterno();
    _c.addListener(_alCambiarExterno);
    _interno.addListener(_alCambiarInterno);
    _foco.addListener(_redibujar);
    _completoAvisado = _c.text.length >= widget.largo;
  }

  @override
  void didUpdateWidget(CampoCodigoSeisCasillas anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.controller != widget.controller) {
      anterior.controller.removeListener(_alCambiarExterno);
      widget.controller.addListener(_alCambiarExterno);
      _alCambiarExterno();
    }
    if (!anterior.enabled && widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !widget.enabled) return;
        // Con el código completo queda activa la última casilla.
        if (_interno.text.length == widget.largo) _activar(widget.largo - 1);
        _abrirTeclado();
      });
    }
  }

  @override
  void dispose() {
    _c.removeListener(_alCambiarExterno);
    _interno.dispose();
    _foco
      ..removeListener(_redibujar)
      ..dispose();
    super.dispose();
  }

  void _redibujar() {
    if (mounted) setState(() {});
  }

  /// La pantalla cambió el código (lo vació, por ejemplo).
  void _alCambiarExterno() {
    if (_sincronizando || _c.text == _digitos) return;
    _sincronizando = true;
    _interno.value = TextEditingValue(
      text: _c.text,
      selection: TextSelection.collapsed(offset: _c.text.length),
    );
    _sincronizando = false;
    _redibujar();
  }

  void _alCambiarInterno() {
    if (_sincronizando) return;
    final sel = _interno.selection;
    // El cursor sobre una casilla ocupada la selecciona: lo que se escriba la
    // sustituye.
    if (sel.isValid && sel.isCollapsed && sel.start < _interno.text.length) {
      _activar(sel.start);
      return;
    }
    final digitos = _digitos;
    final largo = digitos.length;
    _sincronizando = true;
    _c.value = TextEditingValue(
      text: digitos,
      selection: sel.isValid
          ? TextSelection(
              baseOffset: sel.start.clamp(0, largo),
              extentOffset: sel.end.clamp(0, largo),
            )
          : sel,
    );
    _sincronizando = false;
    _redibujar();
  }

  void _activar(int indice) {
    final largo = _interno.text.length;
    _interno.selection = indice < largo
        ? TextSelection(baseOffset: indice, extentOffset: indice + 1)
        : TextSelection.collapsed(offset: largo);
  }

  void _alEscribir(String _) {
    final digitos = _digitos;
    widget.onChanged?.call(digitos);
    final lleno = digitos.length >= widget.largo;
    if (lleno && !_completoAvisado) widget.onCompleto?.call(digitos);
    _completoAvisado = lleno;
    if (lleno && _enBloque) widget.onPegado?.call(digitos);
    _enBloque = false;
  }

  /// Casilla activa: la del cursor, o la primera de la selección.
  int _activa() {
    final sel = _interno.selection;
    final base = sel.isValid ? sel.start : _interno.text.length;
    return base.clamp(0, widget.largo - 1);
  }

  /// Pide el foco y muestra el teclado, también si el campo ya tenía el foco y
  /// el teclado se cerró («atrás», o al volver de otra app).
  void _abrirTeclado() {
    final campo = _llaveCampo.currentState;
    if (campo is TextSelectionGestureDetectorBuilderDelegate) {
      (campo as TextSelectionGestureDetectorBuilderDelegate)
          .editableTextKey
          .currentState
          ?.requestKeyboard();
    }
  }

  void _tocar(int indice) {
    if (!widget.enabled) return;
    _activar(indice);
    _abrirTeclado();
  }

  Future<void> _pegar() async {
    if (!widget.enabled) return;
    final datos = await Clipboard.getData(Clipboard.kTextPlain);
    final codigo = FormatoCodigoPegado.extraer(datos?.text ?? '');
    if (codigo.isEmpty || !mounted) return;
    final recortado = codigo.length > widget.largo
        ? codigo.substring(0, widget.largo)
        : codigo;
    _interno.value = TextEditingValue(
      text: recortado,
      selection: TextSelection.collapsed(offset: recortado.length),
    );
    _enBloque = true;
    _alEscribir(recortado);
    _abrirTeclado();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tema = context.temaCampo;
    final texto = Theme.of(context).textTheme;
    final escala = MediaQuery.textScalerOf(context);
    final codigo = _interno.text;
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
      value: _digitos.split('').join(' '),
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
                          child: KeyedSubtree(
                            key: const Key('campo-codigo-oculto'),
                            child: TextField(
                              key: _llaveCampo,
                              controller: _interno,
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
                                _FormatoPorCasillas(
                                  widget.largo,
                                  (enBloque) => _enBloque = enBloque,
                                ),
                              ],
                              onChanged: _alEscribir,
                              onSubmitted: (_) => widget.onListo?.call(),
                              decoration: const InputDecoration.collapsed(
                                hintText: null,
                              ),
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
                            digito: i < codigo.length ? codigo[i].trim() : '',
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
