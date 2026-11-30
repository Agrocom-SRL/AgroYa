import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Molécula «selector −/+»: una cantidad exacta ([Decimal], nunca `double`)
/// que se ajusta de a [paso] entre [minimo] y [maximo] con dos botones de 52.
/// La cifra va en mono 36/700 dentro de una caja de superficie con borde de
/// 1,5 en el acento (handoff «DronAgro Cliente», 1g y 1j); [leyenda] va
/// debajo («tu contraoferta por ha»).
///
/// No guarda estado: [valor] llega del dueño y [onChanged] devuelve el nuevo.
/// [formato] arma el texto visible («Bs 82»); sin él, el número tal cual. Con
/// el texto del sistema al 200 % la cifra se achica para caber en vez de
/// desbordar. El lector de pantalla lo anuncia como un control ajustable
/// ([etiqueta], valor, subir y bajar).
class SelectorCantidadCampo extends StatelessWidget {
  const SelectorCantidadCampo({
    required this.valor,
    required this.onChanged,
    required this.etiqueta,
    required this.etiquetaMenos,
    required this.etiquetaMas,
    this.paso,
    this.minimo,
    this.maximo,
    this.formato,
    this.leyenda,
    super.key,
  });

  final Decimal valor;

  /// Nulo = bloqueado.
  final ValueChanged<Decimal>? onChanged;

  /// Qué se ajusta, para el lector de pantalla («Tu contraoferta por
  /// hectárea»).
  final String etiqueta;

  /// Etiquetas de los botones («Bajar el precio», «Subir el precio»).
  final String etiquetaMenos;
  final String etiquetaMas;

  /// Cuánto cambia cada toque; por defecto 1.
  final Decimal? paso;
  final Decimal? minimo;
  final Decimal? maximo;
  final String Function(Decimal valor)? formato;
  final String? leyenda;

  /// Lado de cada botón −/+.
  static const double ladoBoton = 52;

  Decimal get _paso => paso ?? Decimal.one;

  String _texto(Decimal v) => formato?.call(v) ?? v.toString();

  Decimal? get _menos {
    final nuevo = valor - _paso;
    if (minimo != null && nuevo < minimo!) return null;
    return nuevo;
  }

  Decimal? get _mas {
    final nuevo = valor + _paso;
    if (maximo != null && nuevo > maximo!) return null;
    return nuevo;
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final menos = onChanged == null ? null : _menos;
    final mas = onChanged == null ? null : _mas;
    return Semantics(
      container: true,
      label: etiqueta,
      value: _texto(valor),
      increasedValue: mas == null ? null : _texto(mas),
      decreasedValue: menos == null ? null : _texto(menos),
      onIncrease: mas == null ? null : () => onChanged!(mas),
      onDecrease: menos == null ? null : () => onChanged!(menos),
      child: Container(
        padding: const EdgeInsets.all(EspaciadoCampo.m),
        decoration: BoxDecoration(
          color: paleta.superficie,
          borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
          border: Border.all(color: paleta.acento, width: 1.5),
        ),
        child: Row(
          children: [
            _BotonPaso(
              clave: const ValueKey('selector-cantidad-menos'),
              icono: Icons.remove_rounded,
              etiqueta: etiquetaMenos,
              onPressed: menos == null ? null : () => onChanged!(menos),
            ),
            const SizedBox(width: EspaciadoCampo.rejilla),
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _texto(valor),
                        key: const ValueKey('selector-cantidad-valor'),
                        maxLines: 1,
                        style: TipografiaCampo.cifraHeroe.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                    ),
                    if (leyenda != null)
                      Text(
                        leyenda!,
                        textAlign: TextAlign.center,
                        style: TipografiaCampo.ayuda.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: EspaciadoCampo.rejilla),
            _BotonPaso(
              clave: const ValueKey('selector-cantidad-mas'),
              icono: Icons.add_rounded,
              etiqueta: etiquetaMas,
              onPressed: mas == null ? null : () => onChanged!(mas),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotonPaso extends StatelessWidget {
  const _BotonPaso({
    required this.clave,
    required this.icono,
    required this.etiqueta,
    required this.onPressed,
  });

  final Key clave;
  final IconData icono;
  final String etiqueta;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return IconButton(
      key: clave,
      tooltip: etiqueta,
      onPressed: onPressed == null
          ? null
          : () {
              HapticaCampo.seleccion();
              onPressed!();
            },
      icon: Icon(icono),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(SelectorCantidadCampo.ladoBoton),
        minimumSize: const Size.square(SelectorCantidadCampo.ladoBoton),
        backgroundColor: paleta.fondo,
        foregroundColor: paleta.texto,
        disabledBackgroundColor: paleta.fondo,
        disabledForegroundColor: paleta.textoSecundario.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RadioCampo.campo),
        ),
      ),
    );
  }
}
