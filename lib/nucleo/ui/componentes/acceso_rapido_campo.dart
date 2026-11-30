import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'contador_campo.dart';
import 'presionable_campo.dart';

/// Molécula «acceso rápido»: superficie (radio 18, 48 de alto como mínimo,
/// padding 10 × 12) con una casilla de ícono de 36 sobre `acentoContenedor`
/// y la etiqueta 14/700 a su lado, que puede envolver a dos líneas; con
/// [apilado], la etiqueta va debajo del ícono. Si hay algo esperando, un
/// [ContadorCampo] en la esquina de la casilla del ícono (en la esquina de
/// la superficie taparía la primera línea de la etiqueta en un teléfono
/// angosto). El contorno sale del flavor (`bordeTarjetaCompacta`): el
/// cliente no lleva borde. Se encoge al presionarlo (`PresionableCampo`).
/// Navega a un destino que ya existe en otro sitio
/// (una pestaña o una página): no lo duplica.
class AccesoRapidoCampo extends StatelessWidget {
  const AccesoRapidoCampo({
    required this.icono,
    required this.etiqueta,
    required this.onTap,
    this.contador = 0,
    this.tonoContador = TonoContador.marca,
    this.apilado = false,
    super.key,
  });

  /// Tono del contador: verde profundo por omisión; ámbar
  /// ([TonoContador.aviso]) cuando lo que espera pide una respuesta de
  /// quien mira (calificaciones pendientes), el 10 % de la regla 60/30/10.
  final TonoContador tonoContador;

  /// La etiqueta va bajo el ícono en vez de a su lado: para casillas donde
  /// alguna palabra no cabe junto al ícono (ver [cabenEnFila]), así no se
  /// cortan palabras. Lo decide quien arma la rejilla.
  final bool apilado;

  final IconData icono;
  final String etiqueta;
  final VoidCallback? onTap;

  /// Cuántas cosas esperan en ese destino; con 0 no hay contador.
  final int contador;

  /// Lado de la casilla del ícono.
  static const double ladoIcono = 36;

  /// Padding de la superficie en fila: 10 arriba y abajo, 12 a la
  /// izquierda y 4 a la derecha, para que una palabra larga
  /// («calificaciones») quepa junto al ícono en un teléfono de 360.
  static const EdgeInsets _paddingFila = EdgeInsets.fromLTRB(
    EspaciadoCampo.m,
    EspaciadoCampo.rejilla,
    EspaciadoCampo.xs,
    EspaciadoCampo.rejilla,
  );

  /// Separación entre la casilla del ícono y la etiqueta en fila.
  static const double _separacion = EspaciadoCampo.s;

  /// Desborde del contador sobre la esquina de la casilla del ícono.
  static const double _desbordeContador = 6;

  /// Etiqueta 14/700 sin el espaciado entre letras que hereda del tema
  /// (el handoff no lo lleva y con él no cabe «calificaciones» en 360).
  static final TextStyle _estiloEtiqueta = TipografiaCampo.etiquetaCampo
      .copyWith(letterSpacing: 0);

  /// Si cada palabra de [etiquetas] cabe junto al ícono en una casilla de
  /// [anchoCasilla], con el escalado de texto del sistema. Si alguna no
  /// cabe, la rejilla apila la etiqueta bajo el ícono.
  static bool cabenEnFila(
    BuildContext context,
    double anchoCasilla,
    Iterable<String> etiquetas,
  ) {
    final disponible =
        anchoCasilla - _paddingFila.horizontal - ladoIcono - _separacion;
    final escala = MediaQuery.textScalerOf(context);
    final direccion = Directionality.of(context);
    final estilo = DefaultTextStyle.of(context).style.merge(_estiloEtiqueta);
    for (final etiqueta in etiquetas) {
      for (final palabra in etiqueta.split(RegExp(r'\s+'))) {
        final medida = TextPainter(
          text: TextSpan(text: palabra, style: estilo),
          textScaler: escala,
          textDirection: direccion,
          maxLines: 1,
        )..layout();
        final ancho = medida.width;
        medida.dispose();
        if (ancho > disponible) return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.tarjetaCompacta);
    final casilla = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: ladoIcono,
          height: ladoIcono,
          decoration: BoxDecoration(
            color: paleta.acentoContenedor,
            borderRadius: BorderRadius.circular(RadioCampo.chip),
          ),
          child: Icon(icono, size: 20, color: paleta.sobreAcentoContenedor),
        ),
        if (contador > 0)
          Positioned(
            top: -_desbordeContador,
            right: -_desbordeContador,
            child: ContadorCampo(
              key: const ValueKey('acceso-contador'),
              valor: contador,
              tono: tonoContador,
            ),
          ),
      ],
    );
    final texto = Text(
      etiqueta,
      style: _estiloEtiqueta.copyWith(color: paleta.texto),
    );
    return Semantics(
      button: true,
      label: contador > 0 ? '$etiqueta, $contador' : etiqueta,
      excludeSemantics: true,
      child: PresionableCampo(
        onTap: onTap,
        forma: forma,
        borde: context.bordeTarjetaCompacta,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.minimo,
          ),
          child: apilado
              ? Padding(
                  padding: const EdgeInsets.all(EspaciadoCampo.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      casilla,
                      const SizedBox(height: EspaciadoCampo.s),
                      texto,
                    ],
                  ),
                )
              : Padding(
                  padding: _paddingFila,
                  child: Row(
                    children: [
                      casilla,
                      const SizedBox(width: _separacion),
                      Expanded(child: texto),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
