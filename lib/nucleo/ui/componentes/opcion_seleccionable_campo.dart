import 'package:flutter/material.dart';

import '../../flavor.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'marca_elegida_campo.dart';

/// Átomo «opción seleccionable»: una casilla de chip o de segmentado. Lo
/// visible mide como mínimo [altoVisible] (40 en el cliente, 48 en el
/// operador) y el área táctil suma un margen transparente de [margenTactil]
/// arriba y abajo hasta [altoTactil] (48 en el cliente, 56 con guantes en
/// el operador, ADR 0008).
///
/// Seleccionada lleva fondo `acentoContenedor`, borde de 1,5 en el acento,
/// texto `sobreAcentoContenedor` y su ícono (el check o el propio de la
/// opción) sobre la marca ámbar de lo elegido ([MarcaElegidaCampo]): el
/// estado nunca depende solo del color. Sin seleccionar: superficie, borde
/// de 1, texto 600 y el ícono propio en el tono secundario.
///
/// La agrupan `GrupoOpcionesCampo` (segmentado o chips) o una pantalla que
/// necesite una sola.
class OpcionSeleccionableCampo extends StatelessWidget {
  const OpcionSeleccionableCampo({
    required this.etiqueta,
    required this.seleccionada,
    required this.onTap,
    this.icono,
    this.expandida = false,
    this.apilada = false,
    super.key,
  });

  final String etiqueta;
  final bool seleccionada;
  final VoidCallback? onTap;

  /// Ícono propio de la opción; seleccionada sin ícono propio muestra un
  /// check. Sin seleccionar, el ícono propio se ve en el tono secundario.
  final IconData? icono;

  /// Centra el contenido en todo el ancho disponible (segmentado).
  final bool expandida;

  /// Pone el ícono sobre la etiqueta: lo pide el segmentado cuando una
  /// opción no entra en una fila (tres opciones en un teléfono chico), para
  /// que la palabra no se parta. Lo decide con [cabeEnFila].
  final bool apilada;

  /// Área táctil mínima del flavor: 48 en el cliente, 56 en el operador.
  static double altoTactil(BuildContext context) =>
      context.temaCampo.flavor == Flavor.operador
      ? ObjetivoTactilCampo.guantes
      : ObjetivoTactilCampo.minimo;

  /// Alto mínimo de lo visible: el área táctil menos el margen de arriba y
  /// de abajo.
  static double altoVisible(BuildContext context) =>
      altoTactil(context) - margenTactil * 2;

  /// Margen transparente (y tocable) arriba y abajo de lo visible.
  static const double margenTactil = EspaciadoCampo.xs;

  static const double _ladoMarca = MarcaElegidaCampo.ladoPorDefecto;
  static const double _separacionIcono = EspaciadoCampo.s - 2;
  static const double _rellenoHorizontal = EspaciadoCampo.m;

  /// Si ícono y [etiqueta] entran en una fila de [ancho] sin partir la
  /// etiqueta, medida en su peso más ancho (seleccionada).
  static bool cabeEnFila(BuildContext context, String etiqueta, double ancho) {
    final medida = TextPainter(
      text: TextSpan(
        text: etiqueta,
        style: TipografiaCampo.etiquetaCampo.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final necesario =
        _rellenoHorizontal * 2 + _ladoMarca + _separacionIcono + medida.width;
    medida.dispose();
    return necesario <= ancho;
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final iconoVisible = seleccionada ? (icono ?? Icons.check_rounded) : icono;
    final forma = BorderRadius.circular(RadioCampo.media);
    final estilo = TipografiaCampo.etiquetaCampo.copyWith(
      fontWeight: seleccionada ? FontWeight.w700 : FontWeight.w600,
      color: seleccionada ? paleta.sobreAcentoContenedor : paleta.texto,
    );
    final texto = Text(etiqueta, textAlign: TextAlign.center, style: estilo);
    // La marca ámbar y el ícono sin elegir ocupan el mismo lado, así la
    // etiqueta no se corre al elegir.
    final Widget? marca = iconoVisible == null
        ? null
        : seleccionada
        ? MarcaElegidaCampo(icono: iconoVisible)
        : SizedBox.square(
            dimension: _ladoMarca,
            child: Icon(
              iconoVisible,
              size: _ladoMarca - 4,
              color: paleta.textoSecundario,
            ),
          );
    final Widget contenido;
    if (marca != null && apilada) {
      contenido = Padding(
        padding: const EdgeInsets.all(EspaciadoCampo.s),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            marca,
            const SizedBox(height: EspaciadoCampo.xs),
            texto,
          ],
        ),
      );
    } else {
      contenido = Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _rellenoHorizontal,
          vertical: EspaciadoCampo.xs,
        ),
        child: Row(
          mainAxisSize: expandida ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (marca != null) ...[
              marca,
              const SizedBox(width: _separacionIcono),
            ],
            Flexible(child: texto),
          ],
        ),
      );
    }
    return Semantics(
      button: true,
      selected: seleccionada,
      label: etiqueta,
      onTap: onTap,
      excludeSemantics: true,
      // El margen táctil también responde al toque: el objetivo completo es
      // de [altoTactil] aunque lo visible sea más bajo.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: margenTactil),
          child: Material(
            color: seleccionada ? paleta.acentoContenedor : paleta.superficie,
            shape: RoundedRectangleBorder(
              borderRadius: forma,
              side: BorderSide(
                color: seleccionada ? paleta.acento : paleta.bordeTarjeta,
                width: seleccionada ? 1.5 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: altoVisible(context)),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: contenido,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
