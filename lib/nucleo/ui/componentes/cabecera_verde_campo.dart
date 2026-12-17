import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../colores_campo.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'barras_sistema_campo.dart';
import 'fondo_pasto_campo.dart';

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
///
/// Con [conPasto] la banda lleva la textura de pasto de la cabecera del
/// perfil ([FondoPastoCampo]) bajo un velo de la cabecera que va de
/// [opacidadVeloPastoArriba] a [opacidadVeloPastoAbajo]; las esquinas y las
/// medidas no cambian. Es la cabecera de las páginas de información
/// (`PaginaPerfilCampo`). En el oscuro el pasto también se ve, bajo un velo
/// verde casi negro ([opacidadVeloPastoOscuroArriba] a
/// [opacidadVeloPastoOscuroAbajo]) que lo oscurece sin aplanarlo y mantiene
/// el título blanco en AAA.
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
    this.conPasto = false,
    this.compacta = false,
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
  /// campana del inicio del operador). Cada uno trae su tamaño táctil.
  final List<Widget> acciones;

  /// Lado táctil de la flecha de volver: 48 en el cliente; el operador pasa
  /// 56 (guantes) o 72 (modo campo).
  final double ladoVolver;

  /// Suma el margen de la barra de estado arriba.
  final bool bajoBarraEstado;

  /// Pinta la textura de pasto bajo el velo (páginas de información).
  final bool conPasto;

  /// Título y subtítulo en una línea cada uno, con elipsis: la banda del
  /// chat, que no debe comerse el alto de la conversación.
  final bool compacta;

  /// Velo de la cabecera sobre el pasto, arriba de la banda. Es el mínimo
  /// que deja el título blanco en 4,5:1 o más sobre el verde más vivo del
  /// pasto en los dos claros y en el oscuro del cliente (el peor, el verde
  /// hierba del claro del operador: 4,55:1). El velo del perfil arranca en
  /// 0,10, pero allí el nombre va en la mitad de abajo.
  static const double opacidadVeloPastoArriba = 0.36;

  /// Velo de la cabecera sobre el pasto, abajo de la banda (el mismo del
  /// perfil en claro).
  static const double opacidadVeloPastoAbajo = 0.45;

  /// Velo del oscuro, arriba. No es la cabecera sino
  /// [ColoresCampo.veloPastoOscuro], un verde casi negro: oscurece el pasto
  /// sin aplanarlo, así las briznas se ven como en el claro y el título
  /// blanco queda en AAA sobre el verde más vivo del pasto (7,2:1).
  static const double opacidadVeloPastoOscuroArriba = 0.45;

  /// Velo del oscuro, abajo.
  static const double opacidadVeloPastoOscuroAbajo = 0.55;

  /// El velo que va sobre el pasto en la paleta de [paleta]: el de la
  /// cabecera en el claro y el verde casi negro en el oscuro. Lo comparten
  /// las bandas con pasto que no usan esta molécula (la de Solicitar).
  static LinearGradient veloPasto(PaletaCampo paleta) {
    final oscuro = paleta.brillo == Brightness.dark;
    final color = oscuro ? ColoresCampo.veloPastoOscuro : paleta.cabecera;
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        color.withValues(
          alpha: oscuro
              ? opacidadVeloPastoOscuroArriba
              : opacidadVeloPastoArriba,
        ),
        color.withValues(
          alpha: oscuro ? opacidadVeloPastoOscuroAbajo : opacidadVeloPastoAbajo,
        ),
      ],
    );
  }

  /// Si la banda lleva el pasto en este tema: con [conPasto], en los dos
  /// temas de las dos apps.
  static bool pintaPasto(BuildContext context, {required bool conPasto}) =>
      conPasto;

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
                    ? TipografiaCampo.metadato.copyWith(
                        color: paleta.sobreCabeceraSecundario,
                      )
                    : TipografiaCampo.metadatoFuerte.copyWith(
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
            maxLines: compacta ? 1 : null,
            overflow: compacta ? TextOverflow.ellipsis : null,
            style:
                (pagina ? TipografiaCampo.tituloPagina : TipografiaCampo.saludo)
                    .copyWith(color: paleta.sobreCabecera),
          ),
        ),
        if (subtitulo != null)
          Text(
            subtitulo!,
            maxLines: compacta ? 1 : null,
            overflow: compacta ? TextOverflow.ellipsis : null,
            style: TipografiaCampo.metadato.copyWith(
              color: paleta.sobreCabeceraSecundario,
            ),
          ),
        if (apilado && datoAccesible != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          datoAccesible,
        ],
      ],
    );

    const forma = BorderRadius.vertical(bottom: Radius.circular(radio));
    final relleno = Padding(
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
    final banda = Container(
      width: double.infinity,
      decoration: BoxDecoration(color: paleta.cabecera, borderRadius: forma),
      child: pintaPasto(context, conPasto: conPasto)
          ? ClipRRect(
              borderRadius: forma,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: FondoPastoCampo(
                      key: ValueKey('cabecera-verde-pasto'),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(gradient: veloPasto(paleta)),
                    ),
                  ),
                  relleno,
                ],
              ),
            )
          : relleno,
    );
    if (!bajoBarraEstado) return banda;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: BarrasSistemaCampo.sobreBanda(paleta.brillo),
      child: banda,
    );
  }
}
