import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../../nucleo/ui/transiciones_campo.dart';

import 'package:agroya/nucleo/marketplace/ui/estado_falla.dart';

import '../domain/solicitud.dart';
import '../domain/solicitudes_repositorio.dart';
import 'historial_cubit.dart';
import '../../calificar/presentation/calificar_pantalla.dart';
import '../../seguimiento/presentation/seguimiento_pantalla.dart';
import 'republicar_solicitud.dart';
import 'solicitud_detalle_pantalla.dart';
import 'tarjeta_solicitud.dart';

/// «Mis solicitudes»: la cabecera verde con pasto (la de las páginas del
/// perfil) con cuánto lleva fumigado el cliente y un gráfico bajo de los
/// últimos meses, los filtros en cápsulas con su cifra y la lista de
/// tarjetas con foto.
class HistorialPantalla extends StatelessWidget {
  const HistorialPantalla({
    this.reloj = DateTime.now,
    this.alPublicar,
    super.key,
  });

  /// Abre «Publicar lote»: la salida de la lista vacía.
  final VoidCallback? alPublicar;

  /// Fija el mes final del gráfico; las pruebas lo reemplazan.
  final DateTime Function() reloj;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          HistorialCubit(context.read<SolicitudesRepositorio>()),
      child: _RecargaPorBus(
        child: _Vista(reloj: reloj, alPublicar: alPublicar),
      ),
    );
  }
}

/// Vuelve a leer la lista ante cualquier cambio del bus (de cualquier
/// solicitud) y al volver la app a primer plano. Sin bus (demo y pruebas) no
/// hace nada.
class _RecargaPorBus extends StatefulWidget {
  const _RecargaPorBus({required this.child});

  final Widget child;

  @override
  State<_RecargaPorBus> createState() => _RecargaPorBusState();
}

class _RecargaPorBusState extends State<_RecargaPorBus> {
  StreamSubscription<void>? _cambios;
  StreamSubscription<void>? _primerPlano;

  @override
  void initState() {
    super.initState();
    final bus = context.read<BusDeCambios?>();
    final cubit = context.read<HistorialCubit>();
    _cambios = bus?.cambios.listen((_) => unawaited(cubit.refrescar()));
    _primerPlano = bus?.alVolverAPrimerPlano.listen(
      (_) => unawaited(cubit.refrescar()),
    );
  }

  @override
  void dispose() {
    unawaited(_cambios?.cancel());
    unawaited(_primerPlano?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Vista extends StatelessWidget {
  const _Vista({required this.reloj, this.alPublicar});

  final DateTime Function() reloj;
  final VoidCallback? alPublicar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<HistorialCubit, HistorialEstado>(
      builder: (context, estado) {
        final cubit = context.read<HistorialCubit>();
        final listo = estado.fase == FaseHistorial.listo;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CabeceraVerdeCampo(
              titulo: l10n.solicitudesMisSolicitudes,
              conPasto: true,
              pie: listo && estado.totalCompletados > 0
                  ? _Resumen(estado: estado, hasta: reloj())
                  : null,
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.media,
                ),
                switchInCurve: MovimientoCampo.entrada,
                switchOutCurve: MovimientoCampo.salida,
                // Cada estado ocupa todo el cuerpo (el esqueleto, a lo ancho).
                layoutBuilder: (actual, anteriores) => Stack(
                  fit: StackFit.expand,
                  children: [...anteriores, ?actual],
                ),
                child: switch (estado.fase) {
                  FaseHistorial.error => EstadoFalla(
                    key: const ValueKey('historial-error'),
                    sinConexion: estado.sinConexion,
                    queNoCargo: l10n.solicitudesTusSolicitudes,
                    alReintentar: cubit.reintentar,
                  ),
                  FaseHistorial.cargando => const _Cargando(
                    key: ValueKey('historial-cargando'),
                  ),
                  FaseHistorial.listo => _Lista(
                    key: const ValueKey('historial-lista'),
                    estado: estado,
                    alPublicar: alPublicar,
                  ),
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Margen lateral del cliente con el ancho de lectura acotado en tableta.
EdgeInsets _relleno(double ancho) {
  final lado = ancho > _anchoLectura + EspaciadoCampo.margenCliente * 2
      ? (ancho - _anchoLectura) / 2
      : EspaciadoCampo.margenCliente;
  return EdgeInsets.fromLTRB(lado, EspaciadoCampo.l, lado, EspaciadoCampo.xl);
}

const double _anchoLectura = 720;

class _Lista extends StatelessWidget {
  const _Lista({required this.estado, this.alPublicar, super.key});

  final HistorialEstado estado;
  final VoidCallback? alPublicar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<HistorialCubit>();
    final visibles = estado.visibles;
    // Cabecera (aviso y filtros) y vacío van primero; las tarjetas se
    // construyen perezosamente, solo las que entran en pantalla.
    final cabecera = <Widget>[
      if (estado.sinConexion) ...[
        AvisoMarketplace(
          tono: TonoAviso.alerta,
          icono: Icons.wifi_off_rounded,
          mensaje: l10n.solicitudesSinConexionVesUltimo,
        ),
        const SizedBox(height: EspaciadoCampo.m),
      ],
      if (estado.servicios.isNotEmpty) ...[
        Wrap(
          spacing: EspaciadoCampo.s,
          children: [
            for (final (filtro, etiqueta) in [
              (FiltroHistorial.todos, l10n.solicitudesTodos),
              (FiltroHistorial.activos, l10n.solicitudesActivos),
              (FiltroHistorial.completados, l10n.solicitudesListos),
            ])
              FiltroChipCampo(
                key: ValueKey('historial-filtro-${filtro.name}'),
                etiqueta: etiqueta,
                cifra: estado.cantidad(filtro),
                seleccionado: estado.filtro == filtro,
                onTap: () => cubit.filtrar(filtro),
              ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.s),
      ],
      if (visibles.isEmpty)
        EstadoVacioMarketplace(
          icono: Icons.inbox_outlined,
          ilustracion: IlustracionCampo.vacioSolicitudes,
          titulo: switch (estado.filtro) {
            FiltroHistorial.todos =>
              l10n.solicitudesTodaviaPublicasteSolicitudes,
            FiltroHistorial.activos => l10n.solicitudesHaySolicitudesCurso,
            FiltroHistorial.completados =>
              l10n.solicitudesTodaviaHayServiciosTerminados,
          },
          detalle: switch (estado.filtro) {
            FiltroHistorial.completados =>
              l10n.solicitudesCuandoOperadorTerminaQueda,
            _ => l10n.solicitudesPublicaLoteComparaLas,
          },
          etiquetaAccion:
              estado.filtro == FiltroHistorial.completados || alPublicar == null
              ? null
              : l10n.publicarLote,
          alAccion: estado.filtro == FiltroHistorial.completados
              ? null
              : alPublicar,
        ),
    ];
    return LayoutBuilder(
      builder: (context, restricciones) {
        final relleno = _relleno(restricciones.maxWidth);
        if (visibles.isEmpty) {
          return ListView(
            padding: relleno,
            children: [
              ...cabecera,
              if (estado.cargandoMas)
                const Center(child: CircularProgressIndicator()),
            ],
          );
        }
        return ListaPaginadaCampo<Solicitud>(
          estado: EstadoListaPaginadaCampo<Solicitud>(
            items: visibles,
            hayMasPaginas: estado.hayMas,
            cargandoMas: estado.cargandoMas,
            errorPagina: estado.errorPagina?.texto(
              AppLocalizations.of(context),
              AppLocalizations.of(context).paginaFalloSolicitudes,
            ),
          ),
          margen: relleno,
          mostrarFin: false,
          esqueletoFila: const EsqueletoListaCampo(
            bloques: [BloqueEsqueleto(alto: 176, radio: RadioCampo.cuadro)],
          ),
          encabezado: cabecera.isEmpty
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: cabecera,
                ),
          separacionTrasEncabezado: 0,
          onRefrescar: cubit.refrescar,
          onCargarMas: cubit.cargarMas,
          constructorItem: (context, s, _) => TarjetaSolicitud(
            key: ValueKey('solicitud-${s.id}'),
            solicitud: s,
            // Tocar la tarjeta abre el trabajo sin saltar a calificar: la
            // calificación se ofrece con su propio botón.
            onTap: () => Navigator.of(context).push(
              TransicionesCampo.detalle<void>(
                (_) => s.calificacion.puedeCalificar
                    ? SeguimientoPantalla(
                        solicitudId: s.id,
                        calificacionOfrecida: true,
                      )
                    : SolicitudDetallePantalla(solicitudId: s.id),
              ),
            ),
            onRepublicar: s.acciones.puedeRepublicar
                ? () => republicarDesdeLista(context, s, cubit.refrescar)
                : null,
            onCalificar: s.calificacion.puedeCalificar
                ? () async {
                    await abrirCalificar(context, s);
                    unawaited(cubit.refrescar());
                  }
                : null,
          ),
        );
      },
    );
  }
}

/// Cuánto lleva fumigado el cliente y cómo se repartió en los últimos seis
/// meses, en el pie de la cabecera.
class _Resumen extends StatelessWidget {
  const _Resumen({required this.estado, required this.hasta});

  final HistorialEstado estado;
  final DateTime hasta;

  static List<String> _meses(AppLocalizations l10n) => [
    l10n.historialMesEne,
    l10n.historialMesFeb,
    l10n.historialMesMar,
    l10n.historialMesAbr,
    l10n.historialMesMay,
    l10n.historialMesJun,
    l10n.historialMesJul,
    l10n.historialMesAgo,
    l10n.historialMesSep,
    l10n.historialMesOct,
    l10n.historialMesNov,
    l10n.historialMesDic,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nombres = _meses(l10n);
    final meses = [
      for (final m in estado.hectareasPorMes(hasta: hasta))
        BarraMesCampo(
          etiqueta: nombres[m.mes.month - 1],
          valor: m.hectareas,
          texto: FormatoMarketplace.hectareasNumero(m.hectareas),
        ),
    ];
    return ResumenHectareasCampo(
      etiqueta: l10n.solicitudesFumigadoConAgroya,
      cifra: FormatoMarketplace.hectareasNumero(estado.hectareasFumigadas),
      detalle: l10n.historialEnServicios(estado.totalCompletados),
      grafico: BarrasMesCampo(
        sobreCabecera: true,
        meses: meses,
        etiquetaSemantica: l10n.historialSemanticaHectareasPorMes(
          [
            for (final m in meses)
              '${m.etiqueta} ${FormatoMarketplace.hectareas(m.valor)}',
          ].join(', '),
        ),
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, restricciones) => SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: _relleno(restricciones.maxWidth),
      child: const EsqueletoColumnaCampo(
        hijos: [
          EsqueletoFiltrosCampo(),
          EsqueletoTarjetaSolicitudCliente(),
          EsqueletoTarjetaSolicitudCliente(),
          EsqueletoTarjetaSolicitudCliente(),
        ],
      ),
    ),
  );
}
