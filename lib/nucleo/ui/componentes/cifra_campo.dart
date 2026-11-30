import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';

/// Cifra de negocio en JetBrains Mono con su unidad ("42,5" + "ha"). Toda
/// cantidad que el usuario compara (hectáreas, Bs/ha, totales, rondas) pasa
/// por aquí o usa los estilos `cifra*` de [TipografiaCampo].
///
/// Recibe el valor ya formateado (miles con punto, decimal con coma): el
/// dinero y las hectáreas nunca viajan como `double`.
///
/// Con [prefijo] («Bs») la moneda va antes de la cifra en Manrope, más chica
/// y en el tono secundario: así «Bs 4.840» no hereda el espacio ancho de la
/// mono ni compite con el número.
class CifraCampo extends StatelessWidget {
  const CifraCampo({
    required this.valor,
    this.unidad,
    this.prefijo,
    this.estilo = TipografiaCampo.cifraGrande,
    this.color,
    this.unidadPegada = false,
    super.key,
  });

  final String valor;
  final String? unidad;

  /// Moneda u otro rótulo antes de la cifra («Bs»).
  final String? prefijo;

  /// Estilo del [prefijo] según el tamaño de la cifra: acompaña sin
  /// competir (17/800 junto a una cifra de 26 o más, 14/700 junto a una de
  /// 17 a 25 y 13/500 junto a una cifra secundaria).
  static TextStyle estiloPrefijo(TextStyle estilo) {
    final tamano = estilo.fontSize ?? 20;
    if (tamano >= 26) return TipografiaCampo.tituloSeccion;
    if (tamano >= 17) return TipografiaCampo.etiquetaCampo;
    return TipografiaCampo.ayuda;
  }

  /// Uno de los estilos `cifra*` de [TipografiaCampo].
  final TextStyle estilo;

  /// Color del valor; por defecto el texto de la paleta.
  final Color? color;

  /// Sin espacio entre el valor y la unidad («61%»): para el porcentaje,
  /// que en una cifra de tarjeta se lee como un solo bloque.
  final bool unidadPegada;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final colorValor = color ?? paleta.texto;
    return Text.rich(
      TextSpan(
        children: [
          if (prefijo != null)
            TextSpan(
              text: '$prefijo ',
              style: estiloPrefijo(
                estilo,
              ).copyWith(color: color ?? paleta.textoSecundario),
            ),
          TextSpan(
            text: valor,
            style: estilo.copyWith(color: colorValor),
          ),
          if (unidad != null)
            TextSpan(
              // «/ha» va pegada a la cifra, y también la unidad marcada con
              // [unidadPegada] («61%»); «ha» o «Bs/ha», con un espacio.
              text: unidadPegada || unidad!.startsWith('/')
                  ? unidad
                  : ' $unidad',
              style: TipografiaCampo.cifraUnidad.copyWith(
                color: color ?? paleta.textoSecundario,
              ),
            ),
        ],
      ),
    );
  }
}
