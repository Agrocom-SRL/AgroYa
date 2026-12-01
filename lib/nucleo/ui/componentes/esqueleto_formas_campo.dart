import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'esqueleto_campo.dart';
import 'fila_accion_campo.dart';
import 'tarjeta_foto_estado_campo.dart';
import 'tarjeta_foto_fila_campo.dart';

/// Esqueletos con la forma de los componentes que van a llegar: la misma
/// superficie, el mismo radio y padding, el avatar redondo donde va un
/// avatar, la miniatura donde va la foto, las líneas de título y subtítulo
/// con anchos distintos, la cápsula donde va una pastilla y la cifra mono
/// donde va un precio. Las medidas salen de las constantes del componente
/// real y de los tokens; el alto de cada línea sigue al texto del sistema.
///
/// Cada variante trae su [EsqueletoPantallaCampo] (un solo «Cargando…»), y
/// una lista de ellas lo comparte si la pantalla las envuelve en uno
/// ([EsqueletoColumnaCampo]). Con «reducir movimiento» no hay barrido.

/// Una línea de texto con el alto del estilo [estilo] (escalado con el
/// texto del sistema), a un [ancho] fijo o a todo el ancho disponible.
class EsqueletoLineaCampo extends StatelessWidget {
  const EsqueletoLineaCampo(this.estilo, {this.ancho, super.key});

  final TextStyle estilo;
  final double? ancho;

  @override
  Widget build(BuildContext context) => EsqueletoCampo(
    ancho: ancho,
    alto: MediaQuery.textScalerOf(context).scale(estilo.fontSize!),
    radio: RadioCampo.xs,
  );
}

/// Superficie de una tarjeta en espera: el color y el borde de la tarjeta
/// real, para que el esqueleto no cambie de fondo al llegar los datos.
class SuperficieEsqueletoCampo extends StatelessWidget {
  const SuperficieEsqueletoCampo({
    required this.child,
    this.padding = const EdgeInsets.all(EspaciadoCampo.m),
    this.radio = RadioCampo.tarjetaCompacta,
    this.bordeDelTema = false,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radio;

  /// Con el borde de las tarjetas compactas del tema (ninguno en el cliente)
  /// en vez del borde tenue de la tarjeta con foto.
  final bool bordeDelTema;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final borde = bordeDelTema
        ? context.bordeTarjetaCompacta
        : BorderSide(color: paleta.borde);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: paleta.superficie,
        borderRadius: BorderRadius.circular(radio),
        border: Border.fromBorderSide(borde),
      ),
      child: child,
    );
  }
}

/// Varias piezas del mismo esqueleto en columna, con un solo «Cargando…».
class EsqueletoColumnaCampo extends StatelessWidget {
  const EsqueletoColumnaCampo({
    required this.hijos,
    this.separacion = EspaciadoCampo.m,
    super.key,
  });

  /// [cantidad] copias de lo que arma [fila].
  factory EsqueletoColumnaCampo.repetido({
    required Widget Function() fila,
    int cantidad = 3,
    double separacion = EspaciadoCampo.m,
    Key? key,
  }) => EsqueletoColumnaCampo(
    key: key,
    separacion: separacion,
    hijos: [for (var i = 0; i < cantidad; i++) fila()],
  );

  final List<Widget> hijos;
  final double separacion;

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < hijos.length; i++) ...[
          if (i > 0) SizedBox(height: separacion),
          hijos[i],
        ],
      ],
    ),
  );
}

/// Fila de cápsulas de filtro («Todos · Activos · Listos»): el alto de un
/// `FiltroChipCampo` y la separación de su `Wrap`.
class EsqueletoFiltrosCampo extends StatelessWidget {
  const EsqueletoFiltrosCampo({
    this.cantidad = 3,
    this.alto = ObjetivoTactilCampo.minimo - EspaciadoCampo.s,
    super.key,
  });

  final int cantidad;
  final double alto;

  /// Anchos de las cápsulas, distintos entre sí.
  static const List<double> _anchos = [72, 96, 84, 90];

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: Wrap(
      spacing: EspaciadoCampo.s,
      runSpacing: EspaciadoCampo.s,
      children: [
        for (var i = 0; i < cantidad; i++)
          EsqueletoCampo(
            ancho: _anchos[i % _anchos.length],
            alto: alto,
            radio: RadioCampo.capsula,
          ),
      ],
    ),
  );
}

/// Dos cifras en fila («Precio» y «Total»): la etiqueta chica y el valor en
/// mono, como `GrupoStatsCampo`.
class _CifrasEsqueleto extends StatelessWidget {
  const _CifrasEsqueleto();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < 2; i++) ...[
        if (i > 0) const SizedBox(width: EspaciadoCampo.l),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              EsqueletoLineaCampo(
                TipografiaCampo.ayuda,
                ancho: i == 0 ? 72 : 48,
              ),
              const SizedBox(height: EspaciadoCampo.xs),
              EsqueletoLineaCampo(
                TipografiaCampo.cifraMedia,
                ancho: i == 0 ? 88 : 112,
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

/// La silueta de `TarjetaFotoEstadoCampo`: foto de 72, título, dato mono,
/// [detalles] con ícono, la pastilla de estado y, con [conPie], el divisor
/// y las dos cifras. La comparten las solicitudes del cliente y los
/// contratos y ofertas del piloto.
class EsqueletoTarjetaFotoEstadoCampo extends StatelessWidget {
  const EsqueletoTarjetaFotoEstadoCampo({
    this.detalles = 2,
    this.conPie = true,
    super.key,
  });

  final int detalles;
  final bool conPie;

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const EsqueletoCampo(
                ancho: TarjetaFotoEstadoCampo.ladoFoto,
                alto: TarjetaFotoEstadoCampo.ladoFoto,
                radio: RadioCampo.media,
              ),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EsqueletoLineaCampo(
                      TipografiaCampo.tituloSeccion,
                      ancho: 156,
                    ),
                    const SizedBox(height: EspaciadoCampo.xs),
                    Wrap(
                      spacing: EspaciadoCampo.m,
                      runSpacing: EspaciadoCampo.xs,
                      children: [
                        for (var i = 0; i < detalles; i++)
                          EsqueletoLineaCampo(
                            TipografiaCampo.ayuda,
                            ancho: i.isEven ? 76 : 56,
                          ),
                      ],
                    ),
                    const SizedBox(height: EspaciadoCampo.s),
                    const EsqueletoCampo(
                      ancho: 96,
                      alto: EspaciadoCampo.xl,
                      radio: RadioCampo.capsula,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (conPie) ...[
            const SizedBox(height: EspaciadoCampo.m),
            const _DivisorEsqueleto(),
            const SizedBox(height: EspaciadoCampo.m),
            const _CifrasEsqueleto(),
          ],
        ],
      ),
    ),
  );
}

class _DivisorEsqueleto extends StatelessWidget {
  const _DivisorEsqueleto();

  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, thickness: 1, color: context.paleta.borde);
}

/// Una solicitud en «Mis solicitudes» del cliente: foto del cultivo, lote,
/// lugar, cultivo, superficie y piloto, la pastilla y el precio con el total.
class EsqueletoTarjetaSolicitudCliente extends StatelessWidget {
  const EsqueletoTarjetaSolicitudCliente({super.key});

  @override
  Widget build(BuildContext context) =>
      const EsqueletoTarjetaFotoEstadoCampo(detalles: 3);
}

/// Un contrato u oferta del piloto («Servicios», «Mis ofertas»): foto, lote,
/// lugar y superficie, la pastilla y el precio acordado con el monto.
class EsqueletoTarjetaContrato extends StatelessWidget {
  const EsqueletoTarjetaContrato({super.key});

  @override
  Widget build(BuildContext context) =>
      const EsqueletoTarjetaFotoEstadoCampo(detalles: 2);
}

/// Una propiedad: la silueta de `TarjetaFotoFilaCampo` (foto de 84 con el
/// nombre, el dato mono y la nota).
class EsqueletoTarjetaPropiedad extends StatelessWidget {
  const EsqueletoTarjetaPropiedad({super.key});

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      padding: const EdgeInsets.all(EspaciadoCampo.s),
      child: Row(
        children: [
          const EsqueletoCampo(
            ancho: TarjetaFotoFilaCampo.ladoFoto,
            alto: TarjetaFotoFilaCampo.ladoFoto,
            radio: RadioCampo.media,
          ),
          const SizedBox(width: EspaciadoCampo.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                EsqueletoLineaCampo(TipografiaCampo.tituloSeccion, ancho: 140),
                const SizedBox(height: EspaciadoCampo.xs),
                EsqueletoLineaCampo(TipografiaCampo.cifraSecundaria, ancho: 96),
                const SizedBox(height: EspaciadoCampo.xs),
                EsqueletoLineaCampo(TipografiaCampo.ayuda, ancho: 112),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Un aviso de la bandeja: la silueta de `TarjetaNotificacionCampo`, con el
/// ícono de 40, el título, el cuerpo en dos líneas y la hora en mono.
class EsqueletoFilaAviso extends StatelessWidget {
  const EsqueletoFilaAviso({super.key});

  /// Lado del ícono de la tarjeta de aviso.
  static const double ladoIcono = 40;

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: EspaciadoCampo.l,
        vertical: EspaciadoCampo.m,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EsqueletoCampo(
            ancho: ladoIcono,
            alto: ladoIcono,
            radio: RadioCampo.media,
          ),
          const SizedBox(width: EspaciadoCampo.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                EsqueletoLineaCampo(TipografiaCampo.tituloTarjeta, ancho: 168),
                const SizedBox(height: EspaciadoCampo.xs),
                EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario),
                const SizedBox(height: EspaciadoCampo.xs),
                EsqueletoLineaCampo(
                  TipografiaCampo.cuerpoSecundario,
                  ancho: 200,
                ),
                const SizedBox(height: EspaciadoCampo.s),
                EsqueletoLineaCampo(TipografiaCampo.datoMono, ancho: 72),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// La bandeja de avisos: las cápsulas de filtro y [filas] avisos.
class EsqueletoBandejaAvisos extends StatelessWidget {
  const EsqueletoBandejaAvisos({this.filas = 5, super.key});

  final int filas;

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: EspaciadoCampo.l),
          child: EsqueletoFiltrosCampo(),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        for (var i = 0; i < filas; i++) const EsqueletoFilaAviso(),
      ],
    ),
  );
}

/// La conversación en espera: burbujas alternadas, las de la otra parte a la
/// izquierda y las propias a la derecha, de ancho y alto distintos, con el
/// radio y el ancho máximo de la burbuja real (80 % de la pantalla).
class EsqueletoBurbujasChat extends StatelessWidget {
  const EsqueletoBurbujasChat({super.key});

  /// Fracción del ancho y alto de cada burbuja; las pares son de la otra
  /// parte.
  static const List<(double, double)> _burbujas = [
    (0.62, EspaciadoCampo.xxxl),
    (0.48, EspaciadoCampo.xxl + EspaciadoCampo.s),
    (0.74, EspaciadoCampo.xxxl + EspaciadoCampo.l),
    (0.40, EspaciadoCampo.xxl + EspaciadoCampo.s),
    (0.66, EspaciadoCampo.xxxl),
  ];

  /// Tope del ancho de una burbuja respecto de la pantalla.
  static const double anchoMaximo = 0.8;

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: LayoutBuilder(
      builder: (context, c) {
        final ancho = c.maxWidth.isFinite
            ? c.maxWidth
            : MediaQuery.sizeOf(context).width;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < _burbujas.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
                child: Align(
                  alignment: i.isEven
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: EsqueletoCampo(
                    ancho: ancho * anchoMaximo * _burbujas[i].$1,
                    alto: _burbujas[i].$2,
                    radio: RadioCampo.tarjetaCompacta,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

/// La tarjeta de una oferta del comparador: letra de 44, alias y estrellas,
/// pastillas, las dos cifras y el botón «Ver oferta» — la silueta de
/// `TarjetaOfertaCampo`.
class EsqueletoTarjetaOfertaCampo extends StatelessWidget {
  const EsqueletoTarjetaOfertaCampo({super.key});

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      radio: RadioCampo.tarjeta,
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const EsqueletoCampo(
                ancho: 44,
                alto: 44,
                radio: RadioCampo.capsula,
              ),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EsqueletoLineaCampo(
                      TipografiaCampo.tituloSeccion,
                      ancho: 128,
                    ),
                    const SizedBox(height: EspaciadoCampo.xs),
                    EsqueletoLineaCampo(TipografiaCampo.ayuda, ancho: 88),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.m),
          const Wrap(
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.s,
            children: [
              EsqueletoCampo(
                ancho: 88,
                alto: EspaciadoCampo.xl,
                radio: RadioCampo.capsula,
              ),
              EsqueletoCampo(
                ancho: 112,
                alto: EspaciadoCampo.xl,
                radio: RadioCampo.capsula,
              ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.m),
          const _CifrasEsqueleto(),
          const SizedBox(height: EspaciadoCampo.m),
          const EsqueletoCampo(
            alto: ObjetivoTactilCampo.minimo,
            radio: RadioCampo.tarjetaCompacta,
          ),
        ],
      ),
    ),
  );
}

/// Un grupo de filas de ajustes (`GrupoFilasCampo`): el rótulo, la
/// superficie y [filas] filas con el ícono de 36, el título, el detalle y el
/// divisor con sangría.
class EsqueletoGrupoFilasCampo extends StatelessWidget {
  const EsqueletoGrupoFilasCampo({
    this.filas = 3,
    this.conTitulo = true,
    this.conDetalle = true,
    super.key,
  });

  final int filas;
  final bool conTitulo;
  final bool conDetalle;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    const sangria =
        EspaciadoCampo.l + FilaAjusteCampo.ladoIcono + EspaciadoCampo.m;
    return EsqueletoPantallaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (conTitulo)
            Padding(
              padding: const EdgeInsets.only(
                left: EspaciadoCampo.xs,
                bottom: EspaciadoCampo.s,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: EsqueletoLineaCampo(TipografiaCampo.etiqueta, ancho: 96),
              ),
            ),
          SuperficieEsqueletoCampo(
            bordeDelTema: true,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < filas; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: sangria,
                      color: paleta.borde,
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EspaciadoCampo.l,
                      vertical: EspaciadoCampo.m,
                    ),
                    child: Row(
                      children: [
                        const EsqueletoCampo(
                          ancho: FilaAjusteCampo.ladoIcono,
                          alto: FilaAjusteCampo.ladoIcono,
                          radio: RadioCampo.chip,
                        ),
                        const SizedBox(width: EspaciadoCampo.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              EsqueletoLineaCampo(
                                TipografiaCampo.cuerpo,
                                ancho: i.isEven ? 132 : 164,
                              ),
                              if (conDetalle) ...[
                                const SizedBox(height: EspaciadoCampo.xs),
                                EsqueletoLineaCampo(
                                  TipografiaCampo.ayuda,
                                  ancho: i.isEven ? 196 : 148,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tres cifras en una tarjeta (`CifrasPerfilCampo`): lotes, servicios,
/// hectáreas.
class EsqueletoCifrasPerfil extends StatelessWidget {
  const EsqueletoCifrasPerfil({super.key});

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      bordeDelTema: true,
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: Column(
                children: [
                  EsqueletoLineaCampo(TipografiaCampo.cifraMedia, ancho: 40),
                  const SizedBox(height: EspaciadoCampo.xs),
                  EsqueletoLineaCampo(TipografiaCampo.ayuda, ancho: 56),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

/// La página de cuenta o de perfil: la banda de cabecera con el avatar
/// redondo, el nombre, el detalle y las estrellas, y bajo ella las cifras y
/// dos grupos de filas. La banda lleva el color de cabecera.
class EsqueletoPerfilCuenta extends StatelessWidget {
  const EsqueletoPerfilCuenta({super.key});

  /// Lado del avatar de la cabecera de perfil.
  static const double ladoAvatar = 88;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return EsqueletoPantallaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              EspaciadoCampo.l,
              MediaQuery.paddingOf(context).top + EspaciadoCampo.xxxl,
              EspaciadoCampo.l,
              EspaciadoCampo.xl,
            ),
            decoration: BoxDecoration(
              color: paleta.cabecera,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(RadioCampo.hoja),
              ),
            ),
            child: Column(
              children: [
                const EsqueletoCampo(
                  ancho: ladoAvatar,
                  alto: ladoAvatar,
                  radio: RadioCampo.capsula,
                  sobreCabecera: true,
                ),
                const SizedBox(height: EspaciadoCampo.m),
                EsqueletoCampo(
                  ancho: 168,
                  alto: MediaQuery.textScalerOf(
                    context,
                  ).scale(TipografiaCampo.tituloBloque.fontSize!),
                  radio: RadioCampo.xs,
                  sobreCabecera: true,
                ),
                const SizedBox(height: EspaciadoCampo.s),
                EsqueletoCampo(
                  ancho: 120,
                  alto: MediaQuery.textScalerOf(
                    context,
                  ).scale(TipografiaCampo.ayuda.fontSize!),
                  radio: RadioCampo.xs,
                  sobreCabecera: true,
                ),
                const SizedBox(height: EspaciadoCampo.s),
                const EsqueletoCampo(
                  ancho: 104,
                  alto: EspaciadoCampo.l,
                  radio: RadioCampo.xs,
                  sobreCabecera: true,
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(EspaciadoCampo.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EsqueletoCifrasPerfil(),
                SizedBox(height: EspaciadoCampo.xl),
                EsqueletoGrupoFilasCampo(),
                SizedBox(height: EspaciadoCampo.xl),
                EsqueletoGrupoFilasCampo(filas: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Quien atiende el servicio (`_FilaPiloto` del seguimiento): avatar
/// redondo de 56, nombre, dato y el botón redondo del chat.
class EsqueletoTarjetaPersona extends StatelessWidget {
  const EsqueletoTarjetaPersona({super.key});

  /// Lado del avatar de la fila.
  static const double ladoAvatar = ObjetivoTactilCampo.guantes;

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Row(
        children: [
          const EsqueletoCampo(
            ancho: ladoAvatar,
            alto: ladoAvatar,
            radio: RadioCampo.capsula,
          ),
          const SizedBox(width: EspaciadoCampo.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                EsqueletoLineaCampo(TipografiaCampo.tituloSeccion, ancho: 136),
                const SizedBox(height: EspaciadoCampo.xs),
                EsqueletoLineaCampo(TipografiaCampo.ayuda, ancho: 96),
              ],
            ),
          ),
          const SizedBox(width: EspaciadoCampo.m),
          const EsqueletoCampo(
            ancho: ObjetivoTactilCampo.minimo,
            alto: ObjetivoTactilCampo.minimo,
            radio: RadioCampo.capsula,
          ),
        ],
      ),
    ),
  );
}

/// La página de detalle de una solicitud o de un servicio: el mapa a sangre
/// (con [altoMapa]; sin él, no hay mapa), la pastilla de estado, el título,
/// la tarjeta del precio con su cifra mono y dos tarjetas de datos. La
/// cabecera y el título de la pantalla se muestran de verdad fuera de este
/// esqueleto.
class EsqueletoDetalleSolicitud extends StatelessWidget {
  const EsqueletoDetalleSolicitud({this.altoMapa, this.margen, super.key});

  /// Alto del mapa; nulo si la pantalla no lleva mapa.
  final double? altoMapa;

  /// Margen lateral; por defecto, el de la pantalla.
  final double? margen;

  @override
  Widget build(BuildContext context) {
    final lado =
        margen ??
        EspaciadoCampo.margenLateral(MediaQuery.sizeOf(context).width);
    return EsqueletoPantallaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (altoMapa != null) EsqueletoCampo(alto: altoMapa!, radio: 0),
          Padding(
            padding: EdgeInsets.fromLTRB(
              lado,
              EspaciadoCampo.l,
              lado,
              EspaciadoCampo.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: EsqueletoCampo(
                    ancho: 112,
                    alto: EspaciadoCampo.xl,
                    radio: RadioCampo.capsula,
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.m),
                Align(
                  alignment: Alignment.centerLeft,
                  child: EsqueletoLineaCampo(
                    TipografiaCampo.tituloPantalla,
                    ancho: 220,
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                Align(
                  alignment: Alignment.centerLeft,
                  child: EsqueletoLineaCampo(TipografiaCampo.ayuda, ancho: 148),
                ),
                const SizedBox(height: EspaciadoCampo.l),
                SuperficieEsqueletoCampo(
                  radio: RadioCampo.tarjeta,
                  padding: const EdgeInsets.all(EspaciadoCampo.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EsqueletoLineaCampo(TipografiaCampo.etiqueta, ancho: 88),
                      const SizedBox(height: EspaciadoCampo.s),
                      EsqueletoLineaCampo(
                        TipografiaCampo.cifraGrande,
                        ancho: 168,
                      ),
                      const SizedBox(height: EspaciadoCampo.m),
                      const _CifrasEsqueleto(),
                    ],
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.l),
                const EsqueletoGrupoFilasCampo(filas: 2, conTitulo: false),
                const SizedBox(height: EspaciadoCampo.l),
                const EsqueletoGrupoFilasCampo(filas: 2, conTitulo: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// El seguimiento de un servicio: quien lo atiende, el título con su cifra,
/// la barra de avance y la tarjeta de la línea de tiempo.
class EsqueletoSeguimiento extends StatelessWidget {
  const EsqueletoSeguimiento({super.key});

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const EsqueletoTarjetaPersona(),
        const SizedBox(height: EspaciadoCampo.l),
        Align(
          alignment: Alignment.centerLeft,
          child: EsqueletoLineaCampo(TipografiaCampo.cifraGrande, ancho: 220),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        const EsqueletoCampo(alto: EspaciadoCampo.s, radio: RadioCampo.capsula),
        const SizedBox(height: EspaciadoCampo.xl),
        const EsqueletoGrupoFilasCampo(filas: 3, conTitulo: false),
      ],
    ),
  );
}

/// El precio final: la tarjeta del monto (cifra mono grande) y las dos
/// acciones.
class EsqueletoPrecioFinal extends StatelessWidget {
  const EsqueletoPrecioFinal({super.key});

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SuperficieEsqueletoCampo(
          radio: RadioCampo.tarjeta,
          padding: const EdgeInsets.all(EspaciadoCampo.xl),
          child: Column(
            children: [
              EsqueletoLineaCampo(TipografiaCampo.etiqueta, ancho: 120),
              const SizedBox(height: EspaciadoCampo.m),
              EsqueletoLineaCampo(TipografiaCampo.cifraDisplay, ancho: 216),
              const SizedBox(height: EspaciadoCampo.l),
              const _DivisorEsqueleto(),
              const SizedBox(height: EspaciadoCampo.l),
              const _CifrasEsqueleto(),
            ],
          ),
        ),
        const SizedBox(height: EspaciadoCampo.l),
        const EsqueletoCampo(
          alto: ObjetivoTactilCampo.guantes,
          radio: RadioCampo.pildora,
        ),
        const SizedBox(height: EspaciadoCampo.m),
        const EsqueletoCampo(
          alto: ObjetivoTactilCampo.minimo,
          radio: RadioCampo.tarjetaCompacta,
        ),
      ],
    ),
  );
}

/// Una calificación recibida: avatar redondo, nombre y estrellas, y el
/// comentario en dos líneas.
class EsqueletoTarjetaCalificacion extends StatelessWidget {
  const EsqueletoTarjetaCalificacion({super.key});

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const EsqueletoCampo(
                ancho: ObjetivoTactilCampo.minimo - EspaciadoCampo.s,
                alto: ObjetivoTactilCampo.minimo - EspaciadoCampo.s,
                radio: RadioCampo.capsula,
              ),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EsqueletoLineaCampo(TipografiaCampo.cuerpo, ancho: 120),
                    const SizedBox(height: EspaciadoCampo.xs),
                    const EsqueletoCampo(
                      ancho: 88,
                      alto: EspaciadoCampo.l,
                      radio: RadioCampo.xs,
                    ),
                  ],
                ),
              ),
              EsqueletoLineaCampo(TipografiaCampo.datoMono, ancho: 56),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.m),
          EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario),
          const SizedBox(height: EspaciadoCampo.xs),
          EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario, ancho: 188),
        ],
      ),
    ),
  );
}

/// Una tarjeta de la flota del piloto: la miniatura de 72 con el modelo y
/// la pastilla de estado, el divisor y tres datos en filas.
class EsqueletoTarjetaDron extends StatelessWidget {
  const EsqueletoTarjetaDron({super.key});

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const EsqueletoCampo(
                ancho: TarjetaFotoEstadoCampo.ladoFoto,
                alto: TarjetaFotoEstadoCampo.ladoFoto,
                radio: RadioCampo.media,
              ),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EsqueletoLineaCampo(
                      TipografiaCampo.tituloSeccion,
                      ancho: 144,
                    ),
                    const SizedBox(height: EspaciadoCampo.xs),
                    EsqueletoLineaCampo(
                      TipografiaCampo.cifraSecundaria,
                      ancho: 104,
                    ),
                    const SizedBox(height: EspaciadoCampo.s),
                    const EsqueletoCampo(
                      ancho: 96,
                      alto: EspaciadoCampo.xl,
                      radio: RadioCampo.capsula,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.m),
          const _DivisorEsqueleto(),
          for (var i = 0; i < 3; i++) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                EsqueletoLineaCampo(TipografiaCampo.ayuda, ancho: 88),
                EsqueletoLineaCampo(
                  TipografiaCampo.cifraSecundaria,
                  ancho: 64 + 16.0 * i,
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

/// Un documento de la verificación: el ícono de 36, el nombre y la pastilla
/// de estado, y el recuadro de la foto con su botón.
class EsqueletoTarjetaDocumento extends StatelessWidget {
  const EsqueletoTarjetaDocumento({super.key});

  /// Alto del recuadro de la foto del documento.
  static const double altoFoto = 96;

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const EsqueletoCampo(
                ancho: FilaAjusteCampo.ladoIcono,
                alto: FilaAjusteCampo.ladoIcono,
                radio: RadioCampo.chip,
              ),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: EsqueletoLineaCampo(
                    TipografiaCampo.cuerpo,
                    ancho: 144,
                  ),
                ),
              ),
              const EsqueletoCampo(
                ancho: 88,
                alto: EspaciadoCampo.xl,
                radio: RadioCampo.capsula,
              ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.m),
          const EsqueletoCampo(alto: altoFoto, radio: RadioCampo.media),
        ],
      ),
    ),
  );
}
