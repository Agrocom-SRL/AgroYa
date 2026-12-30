import 'dart:async';
import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/ui/transiciones_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/aviso_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/cifras_negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/lista_solicitudes_mercado.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/mis_ofertas_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';
import 'package:agroya/operador/negociacion/presentation/refresco_por_bus.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';

/// La pestaña «Ofertas» (pantalla 16): una tarjeta por negociación con lo
/// último que pidió el cliente y lo último que ofreciste. La que espera tu
/// respuesta lleva borde ámbar y va primero. Tocar una tarjeta abre la
/// conversación, donde se acepta, se contraoferta o se rechaza.
///
/// El filtro «Disponibles» lista las solicitudes abiertas del mercado, las
/// mismas de la hoja del mapa (el mismo [MapaSolicitudesCubit] y la misma
/// [ListaSolicitudesMercado]): tocar una abre el detalle, donde se oferta.
class MisOfertasPantalla extends StatelessWidget {
  const MisOfertasPantalla({this.alIrAlMapa, this.estadoCuenta, super.key});

  /// Salida del estado vacío: llevar al mapa de solicitudes.
  final VoidCallback? alIrAlMapa;

  /// Lo que el servidor dice de la cuenta (en espera, documentos), el mismo
  /// que lee el mapa; nulo en pruebas mínimas.
  final EstadoCuentaCubit? estadoCuenta;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              MisOfertasCubit(context.read<NegociacionRepositorio>(), l10n)
                ..cargar(),
        ),
        // Sin avisador: el aviso local de solicitudes nuevas es del mapa.
        BlocProvider(
          create: (context) =>
              MapaSolicitudesCubit(context.read<MercadoRepositorio>())
                ..cargar(),
        ),
      ],
      child: Builder(
        builder: (context) => RefrescoPorBus(
          alRefrescar: () async {
            await context.read<MisOfertasCubit>().cargar();
            if (context.mounted) {
              await context.read<MapaSolicitudesCubit>().refrescar();
            }
          },
          child: MisOfertasVista(
            alIrAlMapa: alIrAlMapa,
            estadoCuenta: estadoCuenta,
          ),
        ),
      ),
    );
  }
}

enum _Pestana { disponibles, activas, ganadas, cerradas }

class MisOfertasVista extends StatefulWidget {
  const MisOfertasVista({this.alIrAlMapa, this.estadoCuenta, super.key});

  final VoidCallback? alIrAlMapa;
  final EstadoCuentaCubit? estadoCuenta;

  @override
  State<MisOfertasVista> createState() => _MisOfertasVistaState();
}

class _MisOfertasVistaState extends State<MisOfertasVista> {
  _Pestana _pestana = _Pestana.activas;

  Future<void> _abrir(ResumenNegociacion n) async {
    await Navigator.of(context).push(
      TransicionesCampo.detalle<void>(
        (_) => NegociacionPantalla(solicitudId: n.solicitudId),
      ),
    );
    if (mounted) context.read<MisOfertasCubit>().cargar();
  }

  /// Una solicitud disponible: el detalle, donde se oferta. Al volver se
  /// releen el mercado y las negociaciones (la oferta nueva pasa a Activas).
  Future<void> _abrirSolicitud(SolicitudAbierta s) async {
    final mercado = context.read<MapaSolicitudesCubit>();
    final ofertas = context.read<MisOfertasCubit>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SolicitudAbiertaPantalla(solicitud: s),
      ),
    );
    if (!mounted) return;
    await Future.wait([mercado.cargar(), ofertas.cargar()]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<MisOfertasCubit, MisOfertasEstado>(
      listenWhen: (a, b) => a.bloqueo == null && b.bloqueo != null,
      listener: (context, estado) =>
          unawaited(mostrarCuentaBloqueada(context, estado.bloqueo!)),
      builder: (context, estado) {
        final cubit = context.read<MisOfertasCubit>();
        final mercado = context.watch<MapaSolicitudesCubit>().state;
        final enMercado = _pestana == _Pestana.disponibles;
        final listo = estado.estado == EstadoMisOfertas.listo;
        final visibles = switch (_pestana) {
          _Pestana.disponibles => const <ResumenNegociacion>[],
          _Pestana.activas => estado.activas,
          _Pestana.ganadas => estado.ganadas,
          _Pestana.cerradas => estado.cerradas,
        };
        final porResponder = listo
            ? estado.activas.where((n) => n.esMiTurno).length
            : 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // La cabecera de pasto de las páginas del perfil; en la banda
            // solo el título blanco y, si te toca responder, la pastilla
            // ámbar con cuántas (el 10 % de la regla 60/30/10).
            CabeceraVerdeCampo(
              titulo: l10n.proveedorNegociacionMisOfertas,
              conPasto: true,
              pie: porResponder == 0
                  ? null
                  : Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ChipEstadoMarketplace(
                        key: const ValueKey('ofertas-por-responder'),
                        etiqueta: l10n.trabajoOfertasPorResponder(porResponder),
                        etiquetaSemantica: l10n.trabajoOfertasPorResponder(
                          porResponder,
                        ),
                        tono: TonoEstado.alerta,
                        icono: Icons.reply_rounded,
                      ),
                    ),
            ),
            if (enMercado && mercado.estado == EstadoMapa.sinRed)
              BannerSinSenalCampo(
                mensaje: l10n.proveedorNegociacionLasSolicitudesLasOfertas,
              )
            else if (!enMercado &&
                (estado.estado == EstadoMisOfertas.sinRed ||
                    (estado.aviso != null && estado.avisoEsError)))
              BannerSinSenalCampo(
                mensaje: estado.estado == EstadoMisOfertas.sinRed
                    ? l10n.proveedorNegociacionTusOfertasVenCon
                    : l10n.proveedorNegociacionQueVesPuedeEstar,
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: enMercado
                    ? context.read<MapaSolicitudesCubit>().cargar
                    : cubit.cargar,
                child: CargaAlFinalCampo(
                  hayMas: !enMercado && listo && estado.hayMas,
                  ocupado: estado.cargandoMas,
                  conError: estado.errorPagina != null,
                  alCargarMas: cubit.cargarMas,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(EspaciadoCampo.l),
                    children: [
                      // Cuatro filtros no caben en 360: la fila se
                      // desliza, como los filtros rápidos del mapa.
                      SingleChildScrollView(
                        key: const ValueKey('ofertas-filtros'),
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: EspaciadoCampo.s,
                          children: [
                            for (final (p, etiqueta, cifra) in [
                              (
                                _Pestana.disponibles,
                                l10n.proveedorNegociacionDisponibles,
                                mercado.estado == EstadoMapa.listo
                                    ? mercado.totalSolicitudes
                                    : null,
                              ),
                              (
                                _Pestana.activas,
                                l10n.proveedorNegociacionActivas,
                                listo ? estado.activas.length : null,
                              ),
                              (
                                _Pestana.ganadas,
                                l10n.proveedorNegociacionGanadas,
                                listo ? estado.ganadas.length : null,
                              ),
                              (
                                _Pestana.cerradas,
                                l10n.proveedorNegociacionCerradas,
                                listo ? estado.cerradas.length : null,
                              ),
                            ])
                              FiltroChipCampo(
                                key: ValueKey('ofertas-filtro-${p.name}'),
                                etiqueta: etiqueta,
                                cifra: cifra,
                                alto: ladoTactilOperador(context),
                                seleccionado: _pestana == p,
                                onTap: () => setState(() => _pestana = p),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.s),
                      if (estado.aviso != null && !estado.avisoEsError) ...[
                        Semantics(
                          liveRegion: true,
                          child: AvisoMarketplace(
                            mensaje: estado.aviso!,
                            icono: Icons.check_circle_rounded,
                          ),
                        ),
                        const SizedBox(height: EspaciadoCampo.m),
                      ],
                      if (enMercado)
                        _Disponibles(
                          mercado: mercado,
                          estadoCuenta: widget.estadoCuenta,
                          alAbrir: _abrirSolicitud,
                        )
                      else
                        switch (estado.estado) {
                          EstadoMisOfertas.cargando =>
                            const EsqueletoColumnaCampo(
                              hijos: [
                                EsqueletoTarjetaContrato(),
                                EsqueletoTarjetaContrato(),
                              ],
                            ),
                          EstadoMisOfertas.sinRed => EstadoErrorMarketplace(
                            sinConexion: true,
                            tablaSinRed: true,
                            titulo: l10n.proveedorNegociacionSinConexion,
                            detalle:
                                l10n.proveedorNegociacionParaVerResponderTus,
                            onReintentar: cubit.cargar,
                          ),
                          EstadoMisOfertas.error => EstadoErrorMarketplace(
                            titulo: l10n
                                .proveedorNegociacionPudimosCargarTusOfertas,
                            detalle:
                                l10n.proveedorNegociacionIntentaNuevoMomento,
                            onReintentar: cubit.cargar,
                          ),
                          EstadoMisOfertas.listo when visibles.isEmpty =>
                            _Vacio(
                              hayOfertas: estado.ofertas.isNotEmpty,
                              pestana: _pestana,
                              alIrAlMapa: widget.alIrAlMapa,
                            ),
                          EstadoMisOfertas.listo => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (estado.aviso != null &&
                                  estado.avisoEsError) ...[
                                AvisoMarketplace(
                                  mensaje: estado.aviso!,
                                  tono: TonoAviso.alerta,
                                ),
                                const SizedBox(height: EspaciadoCampo.m),
                              ],
                              for (final n in visibles) ...[
                                TarjetaNegociacion(
                                  negociacion: n,
                                  alToque: () => _abrir(n),
                                ),
                                const SizedBox(height: EspaciadoCampo.m),
                              ],
                            ],
                          ),
                        },
                      if (!enMercado &&
                          listo &&
                          (estado.hayMas || estado.errorPagina != null))
                        PieDePaginaCampo(
                          cargando: estado.cargandoMas,
                          error: estado.errorPagina?.texto(
                            AppLocalizations.of(context),
                            AppLocalizations.of(context).paginaFalloOfertas,
                          ),
                          onReintentar: cubit.cargarMas,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// «Disponibles»: las solicitudes abiertas del mercado, con la lista del
/// mapa. La cuenta en espera ve el aviso y el acceso a los documentos en su
/// lugar, como en el mapa; con documentos por subir, el aviso va arriba.
class _Disponibles extends StatelessWidget {
  const _Disponibles({
    required this.mercado,
    required this.estadoCuenta,
    required this.alAbrir,
  });

  final MapaSolicitudesEstado mercado;
  final EstadoCuentaCubit? estadoCuenta;
  final ValueChanged<SolicitudAbierta> alAbrir;

  @override
  Widget build(BuildContext context) => ConEstadoCuentaMercado(
    cubit: estadoCuenta,
    builder: (context, servidor) {
      final espera = esperaDelMercado(servidor, mercado);
      if (espera != null) {
        return AvisoEstadoCuenta(
          estado: espera,
          paraOperador: true,
          alVolver: estadoCuenta?.cargar,
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (servidor.conAviso) ...[
            AvisoEstadoCuenta(
              estado: servidor,
              paraOperador: true,
              alVolver: estadoCuenta?.cargar,
            ),
            const SizedBox(height: EspaciadoCampo.m),
          ],
          ListaSolicitudesMercado(
            key: const ValueKey('ofertas-disponibles'),
            estado: mercado,
            visibles: mercado.solicitudes,
            ahora: DateTime.now(),
            alAbrir: alAbrir,
            alVolverDeDocumentos: estadoCuenta?.cargar,
          ),
        ],
      );
    },
  );
}

class _Vacio extends StatelessWidget {
  const _Vacio({
    required this.hayOfertas,
    required this.pestana,
    required this.alIrAlMapa,
  });

  final bool hayOfertas;
  final _Pestana pestana;
  final VoidCallback? alIrAlMapa;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icono, titulo, detalle) = !hayOfertas
        ? (
            Icons.handshake_outlined,
            l10n.proveedorNegociacionTodaviaHicisteOfertas,
            l10n.proveedorNegociacionAbreUnaSolicitudMapa,
          )
        : switch (pestana) {
            // «Disponibles» no usa este vacío: lo dice su propia lista.
            _Pestana.disponibles || _Pestana.activas => (
              Icons.hourglass_empty_rounded,
              l10n.proveedorNegociacionTienesNegociacionesActivas,
              l10n.proveedorNegociacionCuandoOfertesMapaConversacion,
            ),
            _Pestana.ganadas => (
              Icons.emoji_events_outlined,
              l10n.proveedorNegociacionAunGanasteNinguna,
              l10n.proveedorNegociacionLasSolicitudesLasQue,
            ),
            _Pestana.cerradas => (
              Icons.inventory_2_outlined,
              l10n.proveedorNegociacionNadaCerradoTodavia,
              l10n.proveedorNegociacionLasOfertasRechazadasRetiradas,
            ),
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EstadoVacioMarketplace(
          icono: icono,
          ilustracion: IlustracionCampo.vacioMisOfertas,
          titulo: titulo,
          detalle: detalle,
          etiquetaAccion: alIrAlMapa == null
              ? null
              : AppLocalizations.of(context).listaVerLotesMapa,
          alAccion: alIrAlMapa,
        ),
      ],
    );
  }
}

/// Foto decorativa de una negociación: la oferta no trae el cultivo (el
/// operador no conoce al cliente hasta adjudicar), así que se elige una de las
/// fotos del servicio por solicitud, estable entre cargas.
String fotoDeNegociacion(int solicitudId) =>
    _fotosNegociacion[solicitudId % _fotosNegociacion.length];

const _fotosNegociacion = [
  ImagenesCampo.cultivoGenerico,
  ImagenesCampo.dronMontana,
  ImagenesCampo.dronPulverizando,
];

/// Una negociación: foto, el lote o la solicitud, su estado en una pastilla con
/// ícono y texto, y bajo un divisor las dos cifras que importan (lo último
/// que pide el cliente y lo último que ofreciste) con su vencimiento. Con
/// borde ámbar si es tu turno; la pastilla lo dice también con texto.
class TarjetaNegociacion extends StatelessWidget {
  const TarjetaNegociacion({
    required this.negociacion,
    required this.alToque,
    super.key,
  });

  final ResumenNegociacion negociacion;
  final VoidCallback alToque;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final n = negociacion;
    final o = n.ultima;
    final paleta = context.paleta;
    final cliente = n.ultimaDelCliente;
    final mia = n.ultimaMia;
    final (tono, icono, etiqueta) = switch (o.estado) {
      EstadoOferta.vigente when n.esMiTurno => (
        TonoEstado.alerta,
        Icons.reply_rounded,
        l10n.proveedorNegociacionTurno(n.rondaQueSigue),
      ),
      EstadoOferta.vigente => (
        TonoEstado.info,
        Icons.hourglass_top_rounded,
        l10n.proveedorNegociacionEsperando(n.rondaQueSigue),
      ),
      EstadoOferta.aceptada => (
        TonoEstado.exito,
        Icons.verified_rounded,
        l10n.proveedorNegociacionAceptada,
      ),
      EstadoOferta.rechazada => (
        TonoEstado.error,
        Icons.block_rounded,
        l10n.proveedorNegociacionRechazada,
      ),
      _ => (TonoEstado.neutro, Icons.history_rounded, o.estado.etiqueta),
    };
    // La oferta solo trae el departamento: no sirve de título.
    final titulo = o.lote ?? l10n.proveedorNegociacionSolicitud2(o.solicitudId);
    final detalle = [
      l10n.proveedorNegociacionHa3(CifrasNegociacion.ha(o.hectareas)),
      ?n.lugar,
    ].join(' · ');
    final hayCifras = cliente != null || mia != null;
    // Si te toca responder, el vencimiento es una alerta: va en el tono
    // ámbar de texto (AAA en el operador) y en negrita, con su ícono.
    final colorVence = n.esMiTurno ? paleta.alerta : paleta.textoSecundario;
    return TarjetaFotoEstadoCampo(
      foto: fotoDeNegociacion(o.solicitudId),
      titulo: titulo,
      dato: detalle,
      resaltada: n.esMiTurno,
      onTap: alToque,
      etiquetaSemantica: [
        l10n.proveedorNegociacionOfertaSemantica(
          titulo,
          detalle,
          etiqueta,
          cliente == null
              ? ''
              : l10n.proveedorNegociacionPrecioClienteSufijo(
                  CifrasNegociacion.bsHa(cliente.precioHa),
                ),
          mia == null
              ? ''
              : l10n.proveedorNegociacionPrecioMioSufijo(
                  CifrasNegociacion.bsHa(mia.precioHa),
                ),
        ),
        if (o.noDisponible) l10n.operadorOfertaRetiradaPorOtroTrato,
      ].join('. '),
      estado: ChipEstadoMarketplace(
        etiqueta: etiqueta,
        tono: tono,
        icono: icono,
      ),
      pie: !hayCifras && !n.activa && !o.noDisponible
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hayCifras)
                  Wrap(
                    spacing: EspaciadoCampo.xl,
                    runSpacing: EspaciadoCampo.s,
                    children: [
                      if (cliente != null)
                        _Cifra(
                          etiqueta: l10n.proveedorNegociacionCliente2,
                          valor: cliente.precioHa,
                        ),
                      if (mia != null)
                        _Cifra(
                          etiqueta: l10n.proveedorNegociacionTu,
                          valor: mia.precioHa,
                        ),
                    ],
                  ),
                if (o.noDisponible) ...[
                  if (hayCifras) const SizedBox(height: EspaciadoCampo.s),
                  Text(
                    l10n.operadorOfertaRetiradaPorOtroTrato,
                    style: TipografiaCampo.ayuda.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                ],
                if (n.activa) ...[
                  if (hayCifras) const SizedBox(height: EspaciadoCampo.s),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded, size: 16, color: colorVence),
                      const SizedBox(width: EspaciadoCampo.xs),
                      Expanded(
                        child: Text(
                          l10n.proveedorNegociacionVenceLas(
                            FormatoMarketplace.fechaConDia(o.venceEn),
                            FormatoMarketplace.hora(o.venceEn),
                          ),
                          style: TipografiaCampo.ayuda.copyWith(
                            color: colorVence,
                            fontWeight: n.esMiTurno ? FontWeight.w700 : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

class _Cifra extends StatelessWidget {
  const _Cifra({required this.etiqueta, required this.valor});

  final String etiqueta;
  final Decimal valor;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: TipografiaCampo.minimo.copyWith(color: paleta.textoSecundario),
        ),
        CifraCampo(
          valor: CifrasNegociacion.bsHa(valor),
          unidad: 'Bs/ha',
          // La cifra es lo que se compara: un escalón por encima del
          // título de la tarjeta (17) y del rótulo (12).
          estilo: TipografiaCampo.cifraMedia,
        ),
      ],
    );
  }
}
