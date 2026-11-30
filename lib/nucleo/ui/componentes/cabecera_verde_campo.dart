import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Molécula «cabecera verde»: banda en el color de cabecera de la paleta
/// (green-900 en el cliente) con el radio de 32 solo abajo. Sirve a la raíz
/// de una pestaña (Propiedades, 1d) y a una página con «volver» (Comparar
/// ofertas, 1i).
///
/// - Sin [alVolver] es la raíz de una pestaña: [titulo] 24/800 y márgenes
///   de 20.
/// - Con [alVolver] es una página: flecha de 48 y [titulo] 20/800.
/// - [subtitulo] va bajo el título, en mono 13.
/// - A la derecha, un dato corto ([dato]): solo, en mono 13 («4 · 528 ha»);
///   con [etiquetaDato] encima, en mono 16/700 («Tu precio / Bs 80/ha»).
///   [datoSemantico] es lo que lee el lector de pantalla en su lugar.
/// - [pie] va debajo, dentro de la banda (un segmentado, una búsqueda).
///
/// Con [bajoBarraEstado] pinta bajo la hora y la batería (íconos claros) y
/// se ocupa del margen superior del sistema. Desde [escalaApilada] de texto
/// el dato baja bajo el título en vez de apretarlo. No guarda estado.
class CabeceraVerdeCampo extends StatelessWidget {
  const CabeceraVerdeCampo({
    required this.titulo,
    this.subtitulo,
    this.dato,
    this.etiquetaDato,
    this.datoSemantico,
    this.alVolver,
    this.etiquetaVolver,
    this.pie,
    this.acciones = const [],
    this.ladoVolver = ObjetivoTactilCampo.minimo,
    this.bajoBarraEstado = true,
    this.ladoVolver = ObjetivoTactilCampo.minimo,
    super.key,
  });

  final String titulo;

  /// Línea mono bajo el título («Soya · El Palmar · 210 ha»).
  final String? subtitulo;

  /// Cifra corta a la derecha del título.
  final String? dato;

  /// Rótulo sobre [dato] («Tu precio»); con él, la cifra va en 16/700.
  final String? etiquetaDato;

  /// Lo que lee el lector de pantalla en vez del dato («4 propiedades, 528
  /// ha en total»); sin él, lee el rótulo y el dato tal cual.
  final String? datoSemantico;

  /// Sin él no hay flecha (la pantalla es la raíz de una pestaña).
  final VoidCallback? alVolver;

  /// Lo que anuncia el lector de pantalla en «volver»; por defecto, el
  /// texto de Material («Atrás»).
  final String? etiquetaVolver;

  /// Contenido bajo el título, dentro de la banda.
  final Widget? pie;

  /// Botones a la derecha de la fila del título, después del dato (la
  /// campana del inicio del piloto). Cada uno trae su tamaño táctil.
  final List<Widget> acciones;

  /// Lado táctil de la flecha de volver: 48 en el cliente; el piloto pasa
  /// 56 (guantes) o 72 (modo campo).
  final double ladoVolver;

  /// Suma el margen de la barra de estado arriba.
  final bool bajoBarraEstado;

  /// Lado del botón «volver»: 48 por defecto; el piloto pasa 56 (guantes).
  final double ladoVolver;

  /// Radio de las esquinas inferiores.
  static const double radio = RadioCampo.hoja;

  /// Desde esta escala de texto el dato baja bajo el título.
  static const double escalaApilada = 1.3;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final pagina = alVolver != null;
    final apilado =
        MediaQuery.textScalerOf(context).scale(10) / 10 >= escalaApilada;
    final arriba = bajoBarraEstado ? MediaQuery.paddingOf(context).top : 0.0;

    final datoVisible = dato == null
        ? null
        : Column(
            crossAxisAlignment: apilado
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (etiquetaDato != null)
                Text(
                  etiquetaDato!,
                  style: TipografiaCampo.minimo.copyWith(
                    color: paleta.sobreCabeceraSecundario,
                  ),
                ),
              Text(
                dato!,
                style: etiquetaDato == null
                    ? TipografiaCampo.cifraSecundaria.copyWith(
                        color: paleta.sobreCabeceraSecundario,
                      )
                    : TipografiaCampo.cifraDato.copyWith(
                        color: paleta.sobreCabecera,
                      ),
              ),
            ],
          );
    final datoAccesible = datoVisible == null
        ? null
        : datoSemantico == null
        ? Semantics(container: true, child: datoVisible)
        : Semantics(
            label: datoSemantico,
            excludeSemantics: true,
            child: datoVisible,
          );

    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            titulo,
            style:
                (pagina ? TipografiaCampo.tituloPagina : TipografiaCampo.saludo)
                    .copyWith(color: paleta.sobreCabecera),
          ),
        ),
        if (subtitulo != null)
          Text(
            subtitulo!,
            style: TipografiaCampo.cifraSecundaria.copyWith(
              color: paleta.sobreCabeceraSecundario,
            ),
          ),
        if (apilado && datoAccesible != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          datoAccesible,
        ],
      ],
    );

    final banda = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: paleta.cabecera,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(radio),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        pagina ? EspaciadoCampo.xs : EspaciadoCampo.margenCliente,
        arriba + (pagina ? EspaciadoCampo.s : EspaciadoCampo.l),
        EspaciadoCampo.margenCliente,
        pagina ? EspaciadoCampo.l + 2 : EspaciadoCampo.margenCliente,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            // En la raíz, el dato chico se apoya en la base del título; en
            // una página se centra con la flecha.
            crossAxisAlignment: pagina || acciones.isNotEmpty
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.end,
            children: [
              if (pagina) ...[
                IconButton(
                  key: const ValueKey('cabecera-volver'),
                  onPressed: alVolver,
                  tooltip:
                      etiquetaVolver ??
                      MaterialLocalizations.of(context).backButtonTooltip,
                  color: paleta.sobreCabecera,
                  style: IconButton.styleFrom(
                    minimumSize: Size.square(ladoVolver),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: EspaciadoCampo.xs),
              ],
              Expanded(child: textos),
              if (!apilado && datoAccesible != null) ...[
                const SizedBox(width: EspaciadoCampo.m),
                Padding(
                  padding: EdgeInsets.only(bottom: pagina ? 0 : 3),
                  child: datoAccesible,
                ),
              ],
              for (final accion in acciones) ...[
                const SizedBox(width: EspaciadoCampo.s),
                accion,
              ],
            ],
          ),
          if (pie != null) ...[
            const SizedBox(height: EspaciadoCampo.m + 2),
            pie!,
          ],
        ],
      ),
    );
    if (!bajoBarraEstado) return banda;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: banda,
    );
  }
}
