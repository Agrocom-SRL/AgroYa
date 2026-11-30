import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/componentes/foto_decorativa_campo.dart';
import '../../../../ui/imagenes_campo.dart';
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

/// Cabecera verde con pasto con cuántos servicios están en curso, la entrada a la
/// preparación del equipo y una tarjeta con foto y avance por servicio.
class ServiciosLoteVista extends StatelessWidget {
  const ServiciosLoteVista({this.alIrAlMapa, super.key});

  final VoidCallback? alIrAlMapa;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ServiciosLoteCubit, ServiciosLoteEstado>(
      builder: (context, estado) {
        final cubit = context.read<ServiciosLoteCubit>();
        final enCurso = switch (estado) {
          ServiciosLoteListos(:final servicios) =>
            servicios
                .where((s) => s.estado == EstadoServicioLote.enEjecucion)
                .length,
          _ => 0,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // La cabecera de pasto de las páginas del perfil; en la banda
            // solo el título blanco y, debajo, cuántos servicios están en
            // curso en una pastilla blanca (no es una alerta: va sin ámbar).
            CabeceraVerdeCampo(
              titulo: l10n.proveedorEjecucionServicio,
              conPasto: true,
              pie: enCurso == 0
                  ? null
                  : Align(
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
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: cubit.actualizar,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(EspaciadoCampo.l),
                  children: [
                    const AccesoPreparacionEquipo(),
                    const SizedBox(height: EspaciadoCampo.l),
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
                              radio: RadioCampo.tarjetaFoto,
                            ),
                            SizedBox(height: EspaciadoCampo.m),
                            EsqueletoCampo(
                              alto: TarjetaServicioLote.alto,
                              radio: RadioCampo.tarjetaFoto,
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
                        ServiciosLoteListos(:final servicios)
                            when servicios.isEmpty =>
                          Column(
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
                        ServiciosLoteListos(:final servicios) => Column(
                          key: const ValueKey('servicios-lista'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final s in servicios) ...[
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

/// Tono, ícono y texto de un estado del servicio.
(TonoEstado, IconData) estiloEstado(EstadoServicioLote e) => switch (e) {
  EstadoServicioLote.adjudicada => (
    TonoEstado.info,
    Icons.assignment_turned_in_rounded,
  ),
  EstadoServicioLote.enEjecucion => (
    TonoEstado.alerta,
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

/// Un servicio con la foto de su cultivo a sangre, la pastilla del estado
/// (y lo que falta subir) arriba y, en la tarjeta blanca de abajo, el lote,
/// el porcentaje del avance y las hectáreas ejecutadas de las del servicio.
/// Toda la tarjeta abre el servicio.
class TarjetaServicioLote extends StatelessWidget {
  const TarjetaServicioLote({required this.servicio, super.key});

  final ServicioEnLote servicio;

  /// Alto mínimo: una lista de servicios no es la tarjeta destacada del
  /// inicio del cliente (290); se ven dos a la vez en un teléfono grande.
  static const double alto = 220;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = servicio;
    final (_, icono) = estiloEstado(s.estado);
    final haCultivo = hectareasYCultivo(s);
    final titulo = s.terreno?.nombre ?? haCultivo;
    final conLote = s.terreno != null;
    final avance = s.hectareasEjecutadas == null
        ? l10n.proveedorEjecucionSinAvanceMarcado
        : l10n.proveedorEjecucionDeTotal(
            FormatoMarketplace.hectareas(s.hectareasEjecutadas!),
            FormatoMarketplace.hectareas(s.hectareas),
          );
    final monto = s.montoAPagar;
    final (
      String? cifra,
      String? descripcion,
      String? detalle,
    ) = switch (s.estado) {
      EstadoServicioLote.adjudicada => (
        null,
        s.estado.apoyo,
        conLote ? haCultivo : null,
      ),
      EstadoServicioLote.enEjecucion => (
        l10n.trabajoPorciento(
          FormatoMarketplace.numero(s.porcentaje ?? Decimal.zero, decimales: 0),
        ),
        conLote ? haCultivo : null,
        avance,
      ),
      EstadoServicioLote.finalizada => (
        monto == null ? null : FormatoMarketplace.bs(monto),
        monto == null
            ? s.estado.apoyo
            : s.montoConfirmado
            ? l10n.proveedorEjecucionPrecioFinalPagar
            : l10n.proveedorEjecucionPrecioEstimado,
        conLote ? haCultivo : null,
      ),
    };
    void abrir() => Navigator.of(context).push(
      TransicionesCampo.detalle<void>(
        (_) => ServicioLotePantalla(servicioId: s.id),
      ),
    );
    return Semantics(
      button: true,
      onTap: abrir,
      label: l10n.proveedorEjecucionServicioSemantica(
        FormatoMarketplace.hectareas(s.hectareas),
        s.cultivo == null ? '' : l10n.proveedorEjecucionDeCultivo(s.cultivo!),
        s.estado.etiqueta,
        s.pendientes > 0
            ? l10n.proveedorEjecucionPendientesSufijo(s.pendientes)
            : '',
      ),
      excludeSemantics: true,
      child: PresionableCampo(
        onTap: abrir,
        color: Colors.transparent,
        forma: const BorderRadius.all(Radius.circular(RadioCampo.tarjetaFoto)),
        child: TarjetaFotoProgresoCampo(
          foto: fotoDelServicio(s),
          alto: alto,
          titulo: titulo,
          pastilla: Wrap(
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.s,
            children: [
              ChipEstadoMarketplace(
                etiqueta: s.estado.etiqueta,
                tono: TonoEstado.sobreFoto,
                icono: icono,
              ),
              if (s.pendientes > 0 || s.rechazos > 0)
                ChipPendientes(servicio: s, sobreFoto: true),
            ],
          ),
          cifra: cifra,
          descripcion: descripcion,
          progreso: s.estado == EstadoServicioLote.enEjecucion
              ? s.progreso
              : null,
          etiquetaProgreso: avance,
          detalle: detalle,
        ),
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
