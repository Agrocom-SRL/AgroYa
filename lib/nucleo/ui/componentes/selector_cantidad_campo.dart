import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Molécula «selector −/+»: la cifra en mono entre dos botones cuadrados
/// (48 o 52 de lado) que la bajan o la suben de a [paso], sin salir de
/// [minimo] y [maximo]. Sirve para cantidades enteras (número de
/// aplicaciones, 1 a 10) y para montos exactos (precio por hectárea): el
/// valor es un [Decimal], nunca un `double` (ADR 0002).
///
/// Con [editable] la cifra es un campo numérico (teclado decimal) para
/// escribir el valor exacto; lo escrito sale por [onTexto] tal cual y lo
/// interpreta quien lo usa. Los botones avisan por [onCambio] y reescriben
/// el campo con [formatoEdicion].
///
/// Sin estado de negocio: el valor vive en el cubit de la pantalla. Sin
/// [onCambio] queda bloqueado. Con el texto muy ampliado la cifra pasa a su
/// propia línea, sobre los botones, para no cortarse. El lector de pantalla
/// anuncia la cifra como un control ajustable ([etiqueta], valor, subir y
/// bajar con los gestos del sistema) y cada botón con su propia etiqueta.
class SelectorCantidadCampo extends StatefulWidget {
  const SelectorCantidadCampo({
    required this.valor,
    required this.onCambio,
    required this.etiqueta,
    this.etiquetaMenos,
    this.etiquetaMas,
    this.paso,
    this.minimo,
    this.maximo,
    this.formato,
    this.formatoEdicion,
    this.prefijo,
    this.unidad,
    this.lado = ObjetivoTactilCampo.minimo,
    this.estiloValor = TipografiaCampo.cifraMedia,
    this.expandido = false,
    this.editable = false,
    this.textoInicial,
    this.onTexto,
    this.claveCampo,
    super.key,
  });

  /// El valor actual; `null` si todavía no hay (se muestra «—»).
  final Decimal? valor;

  /// El valor nuevo tras tocar − o +; nulo = bloqueado.
  final ValueChanged<Decimal>? onCambio;

  /// Qué se ajusta («Número de aplicaciones»); lo anuncia el lector de
  /// pantalla junto con el valor.
  final String etiqueta;

  /// Etiquetas propias de los botones («Bajar el precio»); por defecto,
  /// «[etiqueta]: restar» y «[etiqueta]: sumar».
  final String? etiquetaMenos;
  final String? etiquetaMas;

  /// Cuánto cambia con cada toque; por defecto 1.
  final Decimal? paso;
  final Decimal? minimo;
  final Decimal? maximo;

  /// Cómo se muestra la cifra («80», «118,40»); por defecto, el número con
  /// coma decimal.
  final String Function(Decimal)? formato;

  /// Cómo se reescribe el campo editable tras un toque; por defecto
  /// [formato].
  final String Function(Decimal)? formatoEdicion;

  /// Antes de la cifra, en el mismo estilo («Bs»).
  final String? prefijo;

  /// Debajo de la cifra, en 13 secundario («por hectárea»).
  final String? unidad;

  /// Lado de los botones: 48 (aplicaciones) o [ladoPrecio] (precio).
  final double lado;

  /// Lado de los botones junto a un precio (publicar, contraofertar).
  static const double ladoPrecio =
      ObjetivoTactilCampo.minimo + EspaciadoCampo.xs;

  /// Estilo de la cifra: `cifraMedia` (20/700) o `cifraHeroe` (36/700).
  final TextStyle estiloValor;

  /// La cifra ocupa todo el ancho entre los botones (tarjeta de precio).
  final bool expandido;

  /// La cifra es un campo para escribir el valor exacto.
  final bool editable;

  /// Lo que trae escrito el campo al aparecer.
  final String? textoInicial;

  /// Lo que se escribe en el campo, tal cual.
  final ValueChanged<String>? onTexto;

  /// Clave del campo editable, para pruebas.
  final Key? claveCampo;

  @override
  State<SelectorCantidadCampo> createState() => _SelectorCantidadCampoState();
}

class _SelectorCantidadCampoState extends State<SelectorCantidadCampo> {
  late final TextEditingController _campo = TextEditingController(
    text: widget.textoInicial ?? '',
  );

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  /// Alto mínimo del área tocable: el lado de los botones, nunca menos de 48.
  double get _alto => math.max(widget.lado, ObjetivoTactilCampo.minimo);

  Decimal get _paso => widget.paso ?? Decimal.one;

  String _formato(Decimal v) =>
      widget.formato?.call(v) ?? v.toString().replaceAll('.', ',');

  bool get _puedeBajar {
    final v = widget.valor;
    if (v == null || widget.onCambio == null) return false;
    final min = widget.minimo;
    return min == null || v - _paso >= min;
  }

  bool get _puedeSubir {
    if (widget.onCambio == null) return false;
    final v = widget.valor;
    final max = widget.maximo;
    if (v == null) return true;
    return max == null || v + _paso <= max;
  }

  void _cambiar(Decimal nuevo) {
    HapticaCampo.seleccion();
    if (widget.editable) {
      final texto = (widget.formatoEdicion ?? _formato)(nuevo);
      _campo.value = TextEditingValue(
        text: texto,
        selection: TextSelection.collapsed(offset: texto.length),
      );
    }
    widget.onCambio?.call(nuevo);
  }

  Decimal get _bajado => widget.valor! - _paso;

  Decimal get _subido {
    final v = widget.valor;
    return v == null ? (widget.minimo ?? _paso) : v + _paso;
  }

  void _bajar() => _cambiar(_bajado);

  void _subir() => _cambiar(_subido);

  String _conPrefijo(String texto) =>
      widget.prefijo == null ? texto : '${widget.prefijo} $texto';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final v = widget.valor;
    final textoValor = v == null ? '—' : _formato(v);
    final estilo = widget.estiloValor.copyWith(color: paleta.texto);
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;

    final cifra = widget.editable
        ? _CifraEditable(
            campo: _campo,
            clave: widget.claveCampo,
            etiqueta: widget.etiqueta,
            prefijo: widget.prefijo,
            estilo: estilo,
            alto: _alto,
            onTexto: widget.onTexto,
          )
        : Semantics(
            label: widget.etiqueta,
            value: _conPrefijo(textoValor),
            increasedValue: _puedeSubir ? _conPrefijo(_formato(_subido)) : null,
            decreasedValue: _puedeBajar ? _conPrefijo(_formato(_bajado)) : null,
            onIncrease: _puedeSubir ? _subir : null,
            onDecrease: _puedeBajar ? _bajar : null,
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _conPrefijo(textoValor),
                textAlign: TextAlign.center,
                style: estilo,
              ),
            ),
          );
    // Una cifra que ya es grande (36) no pasa de 48 con el texto ampliado:
    // así entra entre los botones y se sigue leyendo de un vistazo.
    final escalaCifra = (48 / (widget.estiloValor.fontSize ?? 20)).clamp(
      1.0,
      2.0,
    );
    final centro = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: escalaCifra,
          // Un monto largo («Bs 1.118,40») se achica antes que cortarse; en
          // el campo se achica la tipografía, no el área tocable.
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: _alto),
            child: Center(child: cifra),
          ),
        ),
        if (widget.unidad != null)
          Text(
            widget.unidad!,
            textAlign: TextAlign.center,
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
      ],
    );
    final menos = _BotonCantidad(
      clave: const ValueKey('selector-menos'),
      icono: Icons.remove_rounded,
      etiqueta:
          widget.etiquetaMenos ??
          l10n.componentesCantidadMenos(widget.etiqueta),
      lado: widget.lado,
      onTap: _puedeBajar ? _bajar : null,
    );
    final mas = _BotonCantidad(
      clave: const ValueKey('selector-mas'),
      icono: Icons.add_rounded,
      etiqueta:
          widget.etiquetaMas ?? l10n.componentesCantidadMas(widget.etiqueta),
      lado: widget.lado,
      onTap: _puedeSubir ? _subir : null,
    );

    if (ampliado) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          centro,
          const SizedBox(height: EspaciadoCampo.s),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [menos, mas],
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: widget.expandido ? MainAxisSize.max : MainAxisSize.min,
      children: [
        menos,
        const SizedBox(width: EspaciadoCampo.rejilla),
        if (widget.expandido)
          Expanded(child: centro)
        else
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: EspaciadoCampo.xl),
            child: centro,
          ),
        const SizedBox(width: EspaciadoCampo.rejilla),
        mas,
      ],
    );
  }
}

/// La cifra como campo: prefijo fijo y el número centrado, sin caja (la
/// caja es la tarjeta que lo contiene).
class _CifraEditable extends StatelessWidget {
  const _CifraEditable({
    required this.campo,
    required this.clave,
    required this.etiqueta,
    required this.prefijo,
    required this.estilo,
    required this.alto,
    required this.onTexto,
  });

  final TextEditingController campo;
  final Key? clave;
  final String etiqueta;
  final String? prefijo;
  final TextStyle estilo;

  /// Alto mínimo del campo (el área tocable no baja de aquí).
  final double alto;
  final ValueChanged<String>? onTexto;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => ListenableBuilder(
        listenable: campo,
        builder: (context, _) => _construir(context, c.maxWidth),
      ),
    );
  }

  /// Tipografía que cabe en [ancho]: se reduce la cifra, nunca el campo.
  TextStyle _estiloAjustado(BuildContext context, double ancho) {
    if (!ancho.isFinite) return estilo;
    final base = estilo.fontSize ?? 20;
    final letras = math.max(campo.text.length + (prefijo?.length ?? 0) + 1, 3);
    // La cifra mono mide ~0.62 em por carácter.
    final escala = MediaQuery.textScalerOf(context).scale(10) / 10;
    final cabe = ancho / (letras * 0.62 * escala);
    return estilo.copyWith(fontSize: math.max(math.min(base, cabe), 12.0));
  }

  Widget _construir(BuildContext context, double ancho) {
    final paleta = context.paleta;
    final ajustado = _estiloAjustado(context, ancho);
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (prefijo != null)
          ExcludeSemantics(child: Text('$prefijo ', style: ajustado)),
        Flexible(
          // Objetivo táctil de 48 aunque la cifra sea corta («8»).
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: ObjetivoTactilCampo.guantes,
            ),
            child: IntrinsicWidth(
              child: Semantics(
                label: etiqueta,
                child: TextField(
                  key: clave,
                  controller: campo,
                  onChanged: onTexto,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    LengthLimitingTextInputFormatter(8),
                  ],
                  textAlign: TextAlign.center,
                  style: ajustado,
                  cursorColor: paleta.acentoTexto,
                  decoration: InputDecoration(
                    isDense: true,
                    constraints: BoxConstraints(minHeight: alto),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: EspaciadoCampo.xs,
                    ),
                    hintText: '0',
                    hintStyle: ajustado.copyWith(color: paleta.bordeFuerte),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BotonCantidad extends StatelessWidget {
  const _BotonCantidad({
    required this.clave,
    required this.icono,
    required this.etiqueta,
    required this.lado,
    required this.onTap,
  });

  final Key clave;
  final IconData icono;
  final String etiqueta;
  final double lado;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final activo = onTap != null;
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        lado > ObjetivoTactilCampo.minimo ? RadioCampo.campo : RadioCampo.media,
      ),
    );
    return Semantics(
      button: true,
      enabled: activo,
      label: etiqueta,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        key: clave,
        color: paleta.fondo,
        shape: forma,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: lado,
            child: Icon(
              icono,
              color: activo
                  ? paleta.texto
                  : paleta.textoSecundario.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
