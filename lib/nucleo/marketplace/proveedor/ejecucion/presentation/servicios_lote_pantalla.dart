import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/componentes/foto_decorativa_campo.dart';
import '../../../../ui/componentes/tarjeta_foto_estado_campo.dart';
import '../../../../ui/imagenes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../../ui/transiciones_campo.dart';
import '../../../ui/marketplace_ui.dart';
import '../di/dependencias_ejecucion.dart';
import '../domain/ejecucion.dart';
import '../../preparacion/presentation/preparacion_pantalla.dart';
import 'ejecucion_cubits.dart';
import 'servicio_lote_pantalla.dart';

/// La pestaña «Servicio»: los servicios adjudicados del equipo, que se ven y
/// se operan sin red. Lee de la base local.
class ServiciosLotePantalla extends StatelessWidget {
  const ServiciosLotePantalla({this.alIrAlMapa, super.key});

  /// Salida de la lista vacía: «Ver lotes en el mapa».
  final VoidCallback? alIrAlMapa;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          ServiciosLoteCubit(context.read<DependenciasEjecucion>().repositorio)
            ..iniciar(),
      child: ServiciosLoteVista(alIrAlMapa: alIrAlMapa),
    );
  }
}

/// Qué servicios muestra la lista.
enum FiltroServicios { todos, enCurso, terminados }

/// Cabecera verde con pasto (la de «Mis solicitudes» del cliente) con
/// cuántos servicios están en curso y cuánto lleva fumigado el equipo, la
/// entrada a la preparación, los filtros en cápsulas y una tarjeta con foto
/// por servicio. El filtro es de la vista: no cambia lo que lee el cubit.
class ServiciosLoteVista extends StatefulWidget {
  const ServiciosLoteVista({this.alIrAlMapa, super.key});

  final VoidCallback? alIrAlMapa;

  @override
  State<ServiciosLoteVista> createState() => _ServiciosLoteVistaState();
}

class _ServiciosLoteVistaState extends State<ServiciosLoteVista> {
  FiltroServicios _filtro = FiltroServicios.todos;

  static bool _entra(ServicioEnLote s, FiltroServicios f) => switch (f) {
    FiltroServicios.todos => true,
    FiltroServicios.enCurso => s.estado != EstadoServicioLote.finalizada,
    FiltroServicios.terminados => s.estado == EstadoServicioLote.finalizada,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final alIrAlMapa = widget.alIrAlMapa;
    final ladoTactil = context.paleta.esCampo
        ? ObjetivoTactilCampo.campo
        : ObjetivoTactilCampo.guantes;
    return BlocBuilder<ServiciosLoteCubit, ServiciosLoteEstado>(
      builder: (context, estado) {
        final cubit = context.read<ServiciosLoteCubit>();
        final servicios = switch (estado) {
          ServiciosLoteListos(:final servicios) => servicios,
          _ => const <ServicioEnLote>[],
        };
        final enCurso = servicios
            .where((s) => s.estado == EstadoServicioLote.enEjecucion)
            .length;
        final terminados = servicios
            .where((s) => s.estado == EstadoServicioLote.finalizada)
            .toList();
        final fumigadas = terminados.fold(
          Decimal.zero,
          (a, s) => a + (s.hectareasEjecutadas ?? Decimal.zero),
        );
        final visibles = [
          for (final s in servicios)
            if (_entra(s, _filtro)) s,
        ];
        final filtros = [
          (FiltroServicios.todos, l10n.serviciosFiltroTodos),
          (FiltroServicios.enCurso, l10n.serviciosFiltroEnCurso),
          (FiltroServicios.terminados, l10n.serviciosFiltroTerminados),
        ];
        final terminadosElegido = _filtro == FiltroServicios.terminados;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // La cabecera de pasto de las páginas del perfil; en la banda
            // solo el título blanco y, debajo, cuántos servicios están en
            // curso en una pastilla blanca (no es una alerta: va sin ámbar)
            // y, si ya terminó alguno, cuánto lleva fumigado.
            CabeceraVerdeCampo(
              titulo: l10n.proveedorEjecucionServicio,
              conPasto: true,
              pie: enCurso == 0 && terminados.isEmpty
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (enCurso > 0)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: ChipEstadoMarketplace(
                              key: const ValueKey('servicios-en-curso'),
                              etiqueta: l10n.trabajoServiciosEnCurso(enCurso),
                              etiquetaSemantica: l10n.trabajoServiciosEnCurso(
                                enCurso,
                              ),
                              tono: TonoEstado.sobreFoto,
                              icono: Icons.flight_takeoff_rounded,
                            ),
                          ),
                        if (enCurso > 0 && terminados.isNotEmpty)
                          const SizedBox(height: EspaciadoCampo.m),
                        if (terminados.isNotEmpty)
                          ResumenHectareasCampo(
                            etiqueta: l10n.solicitudesFumigadoConAgrocom,
                            cifra: FormatoMarketplace.hectareasNumero(
                              fumigadas,
                            ),
                            detalle: l10n.historialEnServicios(
                              terminados.length,
                            ),
                          ),
                      ],
                    ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: cubit.actualizar,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(EspaciadoCampo.l),
                  children: [
                    const AccesoPreparacionEquipo(),
                    const SizedBox(height: EspaciadoCampo.m),
                    if (servicios.isNotEmpty) ...[
                      Wrap(
                        spacing: EspaciadoCampo.s,
                        children: [
                          for (final (filtro, etiqueta) in filtros)
                            FiltroChipCampo(
                              key: ValueKey('servicios-filtro-${filtro.name}'),
                              etiqueta: etiqueta,
                              cifra: servicios
                                  .where((s) => _entra(s, filtro))
                                  .length,
                              seleccionado: _filtro == filtro,
                              alto: ladoTactil,
                              onTap: () => setState(() => _filtro = filtro),
                            ),
                        ],
                      ),
                      const SizedBox(height: EspaciadoCampo.s),
                    ],
                    AnimatedSwitcher(
                      duration: MovimientoCampo.duracion(
                        context,
                        MovimientoCampo.media,
                      ),
                      switchInCurve: MovimientoCampo.entrada,
                      child: switch (estado) {
                        ServiciosLoteCargando() => const Column(
                          key: ValueKey('servicios-cargando'),
                          children: [
                            EsqueletoCampo(
                              alto: TarjetaServicioLote.alto,
                              radio: RadioCampo.tarjetaCompacta,
                            ),
                            SizedBox(height: EspaciadoCampo.m),
                            EsqueletoCampo(
                              alto: TarjetaServicioLote.alto,
                              radio: RadioCampo.tarjetaCompacta,
                            ),
                          ],
                        ),
                        ServiciosLoteError() => EstadoErrorMarketplace(
                          key: const ValueKey('servicios-error'),
                          titulo:
                              l10n.proveedorEjecucionPudimosLeerTusServicios,
                          detalle: l10n.proveedorEjecucionCierraAbreAppQue,
                          onReintentar: cubit.iniciar,
                        ),
                        ServiciosLoteListos() when servicios.isEmpty => Column(
                          key: const ValueKey('servicios-vacio'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const FotoDecorativaCampo(
                              foto: ImagenesCampo.dronPreparacion,
                            ),
                            EstadoVacioMarketplace(
                              etiquetaAccion: alIrAlMapa == null
                                  ? null
                                  : l10n.listaVerLotesMapa,
                              alAccion: alIrAlMapa,
                              icono: Icons.flight_takeoff_outlined,
                              titulo: l10n
                                  .proveedorEjecucionTodaviaTienesServicioAdjudicado,
                              detalle: l10n
                                  .proveedorEjecucionCuandoClienteElijaServicio,
                            ),
                          ],
                        ),
                        ServiciosLoteListos() when visibles.isEmpty =>
                          EstadoVacioMarketplace(
                            key: ValueKey('servicios-vacio-${_filtro.name}'),
                            icono: terminadosElegido
                                ? Icons.task_alt_rounded
                                : Icons.flight_takeoff_outlined,
                            titulo: terminadosElegido
                                ? l10n.serviciosFiltroVacioTerminados
                                : l10n.serviciosFiltroVacioEnCurso,
                            detalle: terminadosElegido
                                ? l10n.serviciosFiltroVacioTerminadosDetalle
                                : l10n.serviciosFiltroVacioEnCursoDetalle,
                          ),
                        ServiciosLoteListos() => Column(
                          key: ValueKey('servicios-lista-${_filtro.name}'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final s in visibles) ...[
                              TarjetaServicioLote(servicio: s),
                              const SizedBox(height: EspaciadoCampo.m),
                            ],
                          ],
                        ),
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Tono e ícono de un estado del servicio: lo que avanza en verde y lo que
/// espera empezar en información. El ámbar queda para lo urgente.
(TonoEstado, IconData) estiloEstado(EstadoServicioLote e) => switch (e) {
  EstadoServicioLote.adjudicada => (
    TonoEstado.info,
    Icons.assignment_turned_in_rounded,
  ),
  EstadoServicioLote.enEjecucion => (
    TonoEstado.exito,
    Icons.flight_takeoff_rounded,
  ),
  EstadoServicioLote.finalizada => (
    TonoEstado.exito,
    Icons.check_circle_rounded,
  ),
};

/// «80 ha · Soya»: las hectáreas del servicio y su cultivo.
String hectareasYCultivo(ServicioEnLote s) =>
    [FormatoMarketplace.hectareas(s.hectareas), ?s.cultivo].join(' · ');

/// La foto decorativa del servicio: la de su cultivo o la genérica.
String fotoDelServicio(ServicioEnLote s) => s.cultivo == null
    ? ImagenesCampo.cultivoGenerico
    : ImagenesCampo.deCultivo(s.cultivo!);

/// «Soya» a partir de «soya».
String _cultivoVisible(String cultivo) =>
    cultivo.isEmpty ? cultivo : cultivo[0].toUpperCase() + cultivo.substring(1);

/// Un servicio en la lista: la tarjeta con foto y estado del catálogo
/// (`TarjetaFotoEstadoCampo`, la misma de «Mis solicitudes» del cliente y
/// de «Mis ofertas»). Arriba, la foto del cultivo, el lote, dónde queda, el
/// cultivo y las hectáreas con su ícono, y la pastilla del estado (con lo
/// que falta subir); abajo, el avance «52 de 85,5 ha · 61%», el precio
/// acordado y el total, o el precio final. Toda la tarjeta abre el servicio.
class TarjetaServicioLote extends StatelessWidget {
  const TarjetaServicioLote({required this.servicio, super.key});

  final ServicioEnLote servicio;

  /// Alto del esqueleto mientras se lee la base local.
  static const double alto = 176;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = servicio;
    final (tono, icono) = estiloEstado(s.estado);
    final hectareas = FormatoMarketplace.hectareas(s.hectareas);
    final monto = s.montoAPagar;
    final porcentaje = FormatoMarketplace.numero(
      s.porcentaje ?? Decimal.zero,
      decimales: 0,
    );
    final hechas = s.hectareasEjecutadas == null
        ? '0'
        : FormatoMarketplace.hectareasNumero(s.hectareasEjecutadas!);
    final total = FormatoMarketplace.hectareasNumero(s.hectareas);
    final precio = s.precioHaAcordado;
    final Widget? pie = switch (s.estado) {
      EstadoServicioLote.enEjecucion => AvanceHectareasCampo(
        hecho: hechas,
        deTotal: l10n.listaDeHectareas(total),
        porcentaje: porcentaje,
        fraccion: s.progreso,
        etiquetaSemantica: l10n.listaAvanceSemantica(hechas, total, porcentaje),
      ),
      EstadoServicioLote.finalizada when monto != null => DatoCifraCampo(
        etiqueta: s.montoConfirmado
            ? l10n.proveedorEjecucionPrecioFinalPagar
            : l10n.proveedorEjecucionPrecioEstimado,
        valor: FormatoMarketplace.bsNumero(monto),
        unidad: 'Bs',
        destacado: true,
      ),
      EstadoServicioLote.adjudicada when precio != null => GrupoStatsCampo(
        children: [
          DatoCifraCampo(
            etiqueta: l10n.solicitudesPrecioAcordado,
            valor: FormatoMarketplace.bsNumero(precio),
            unidad: 'Bs/ha',
          ),
          DatoCifraCampo(
            etiqueta: l10n.solicitudesTotal,
            valor: FormatoMarketplace.bsNumero(precio * s.hectareas),
            unidad: 'Bs',
            destacado: true,
          ),
        ],
      ),
      _ => null,
    };
    return TarjetaFotoEstadoCampo(
      foto: fotoDelServicio(s),
      titulo: s.terreno?.nombre ?? hectareasYCultivo(s),
      detalles: [
        if (s.terreno != null)
          DetalleIconoCampo(
            icono: Icons.place_outlined,
            texto: s.terreno!.zona,
          ),
        if (s.cultivo != null)
          DetalleIconoCampo(
            iconoAgrocom: IconoAgrocomId.cultivo,
            texto: _cultivoVisible(s.cultivo!),
          ),
        DetalleIconoCampo(
          iconoAgrocom: IconoAgrocomId.hectarea,
          texto: hectareas,
        ),
      ],
      estado: Wrap(
        spacing: EspaciadoCampo.s,
        runSpacing: EspaciadoCampo.s,
        children: [
          ChipEstadoMarketplace(
            etiqueta: s.estado.etiqueta,
            tono: tono,
            icono: icono,
          ),
          if (s.pendientes > 0 || s.rechazos > 0) ChipPendientes(servicio: s),
        ],
      ),
      pie: pie,
      onTap: () => Navigator.of(context).push(
        TransicionesCampo.detalle<void>(
          (_) => ServicioLotePantalla(servicioId: s.id),
        ),
      ),
      etiquetaSemantica: l10n.proveedorEjecucionServicioSemantica(
        hectareas,
        s.cultivo == null ? '' : l10n.proveedorEjecucionDeCultivo(s.cultivo!),
        s.estado.etiqueta,
        s.pendientes > 0
            ? l10n.proveedorEjecucionPendientesSufijo(s.pendientes)
            : '',
      ),
    );
  }
}

/// Lo que falta subir o lo que el servidor rechazó, con texto e ícono (no
/// solo color). Sin pendientes ni rechazos, con [mostrarEnviado], dice
/// «Todo enviado»: el piloto sabe que lo marcado en el lote ya llegó.
class ChipPendientes extends StatelessWidget {
  const ChipPendientes({
    required this.servicio,
    this.sobreFoto = false,
    this.mostrarEnviado = false,
    super.key,
  });

  final ServicioEnLote servicio;

  /// Pastilla blanca para ir sobre la foto de la tarjeta.
  final bool sobreFoto;

  /// Sin nada por subir, muestra «Todo enviado» en vez de nada.
  final bool mostrarEnviado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = servicio;
    if (s.rechazos > 0) {
      return ChipEstadoMarketplace(
        etiqueta: s.rechazos == 1
            ? l10n.proveedorEjecucionRegistroRechazado
            : l10n.proveedorEjecucionRegistrosRechazados(s.rechazos),
        tono: TonoEstado.error,
        icono: Icons.error_outline_rounded,
      );
    }
    if (s.pendientes == 0) {
      if (!mostrarEnviado) return const SizedBox.shrink();
      return ChipEstadoMarketplace(
        etiqueta: l10n.trabajoSyncTodoEnviado,
        tono: sobreFoto ? TonoEstado.sobreFoto : TonoEstado.exito,
        icono: Icons.cloud_done_rounded,
      );
    }
    return ChipEstadoMarketplace(
      etiqueta: s.pendientes == 1
          ? l10n.proveedorEjecucionCosaPorSubir
          : l10n.proveedorEjecucionCosasPorSubir(s.pendientes),
      tono: sobreFoto ? TonoEstado.sobreFoto : TonoEstado.info,
      icono: Icons.cloud_upload_outlined,
    );
  }
}
