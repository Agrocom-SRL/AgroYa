import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/ui/transiciones_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/calificar_cliente/presentation/calificar_cliente_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/refresco_por_bus.dart';
import 'package:agroya/operador/contratos/di/dependencias_contratos.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/contratos/presentation/contratos_cubit.dart';

/// La pestaña «Servicio»: los contratos adjudicados del equipo, con lo
/// acordado y el contacto del cliente. Se leen en línea; sin red muestra el
/// error con «Reintentar» y el pull-to-refresh vuelve a pedirlos.
class ContratosPantalla extends StatelessWidget {
  const ContratosPantalla({this.alIrAlMapa, super.key});

  /// Salida de la lista vacía: «Ver lotes en el mapa».
  final VoidCallback? alIrAlMapa;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          ContratosCubit(context.read<DependenciasContratos>().contratos)
            ..cargar(),
      child: Builder(
        builder: (context) => RefrescoPorBus(
          alRefrescar: context.read<ContratosCubit>().actualizar,
          child: ContratosVista(alIrAlMapa: alIrAlMapa),
        ),
      ),
    );
  }
}

/// Qué servicios muestra la lista.
enum FiltroServicios { todos, enCurso, terminados }

/// Cabecera verde con pasto (la de «Mis solicitudes» del cliente) con
/// cuántos contratos están en ejecución, los filtros en cápsulas y una
/// tarjeta con foto por contrato. El filtro es de la vista: no cambia lo que
/// lee el cubit.
class ContratosVista extends StatefulWidget {
  const ContratosVista({this.alIrAlMapa, super.key});

  final VoidCallback? alIrAlMapa;

  @override
  State<ContratosVista> createState() => _ContratosVistaState();
}

class _ContratosVistaState extends State<ContratosVista> {
  FiltroServicios _filtro = FiltroServicios.todos;

  static bool _entra(Contrato s, FiltroServicios f) => switch (f) {
    FiltroServicios.todos => true,
    FiltroServicios.enCurso => s.estado.activo,
    FiltroServicios.terminados => !s.estado.activo,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final alIrAlMapa = widget.alIrAlMapa;
    final ladoTactil = context.paleta.esCampo
        ? ObjetivoTactilCampo.campo
        : ObjetivoTactilCampo.guantes;
    return BlocBuilder<ContratosCubit, ContratosEstado>(
      builder: (context, estado) {
        final cubit = context.read<ContratosCubit>();
        final servicios = switch (estado) {
          ContratosListos(:final contratos) => contratos,
          _ => const <Contrato>[],
        };
        final enCurso = servicios.where((s) => s.estado.activo).length;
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
            // solo el título blanco y, debajo, cuántos contratos están en
            // ejecución en una pastilla blanca (no es una alerta: va sin
            // ámbar).
            CabeceraVerdeCampo(
              titulo: l10n.proveedorEjecucionServicio,
              conPasto: true,
              pie: enCurso == 0
                  ? null
                  : Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ChipEstadoMarketplace(
                        key: const ValueKey('servicios-en-curso'),
                        etiqueta: l10n.contratoServiciosEnEjecucion(enCurso),
                        etiquetaSemantica: l10n.contratoServiciosEnEjecucion(
                          enCurso,
                        ),
                        tono: TonoEstado.sobreFoto,
                        icono: Icons.assignment_turned_in_rounded,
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
                    if (estado case ContratosListos(
                      actualizacionFallo: true,
                    )) ...[
                      AvisoMarketplace(
                        key: const ValueKey('servicios-actualizacion-fallo'),
                        mensaje: l10n.contratosActualizacionFallo,
                        tono: TonoAviso.alerta,
                        icono: Icons.wifi_off_rounded,
                      ),
                      const SizedBox(height: EspaciadoCampo.m),
                    ],
                    AnimatedSwitcher(
                      duration: MovimientoCampo.duracion(
                        context,
                        MovimientoCampo.media,
                      ),
                      switchInCurve: MovimientoCampo.entrada,
                      child: switch (estado) {
                        ContratosCargando() => const EsqueletoColumnaCampo(
                          key: ValueKey('servicios-cargando'),
                          hijos: [
                            EsqueletoTarjetaContrato(),
                            EsqueletoTarjetaContrato(),
                          ],
                        ),
                        ContratosError(:final sinRed) => EstadoErrorMarketplace(
                          key: const ValueKey('servicios-error'),
                          titulo: l10n.contratosErrorTitulo,
                          detalle: sinRed
                              ? l10n.contratosErrorSinRed
                              : l10n.contratosErrorDetalle,
                          sinConexion: sinRed,
                          onReintentar: cubit.cargar,
                        ),
                        ContratosListos() when servicios.isEmpty => Column(
                          key: const ValueKey('servicios-vacio'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            EstadoVacioMarketplace(
                              etiquetaAccion: alIrAlMapa == null
                                  ? null
                                  : l10n.listaVerLotesMapa,
                              alAccion: alIrAlMapa,
                              icono: Icons.assignment_turned_in_outlined,
                              ilustracion: IlustracionCampo.vacioServicios,
                              titulo: l10n
                                  .proveedorEjecucionTodaviaTienesServicioAdjudicado,
                              detalle: l10n
                                  .proveedorEjecucionCuandoClienteElijaServicio,
                            ),
                          ],
                        ),
                        ContratosListos() when visibles.isEmpty =>
                          EstadoVacioMarketplace(
                            key: ValueKey('servicios-vacio-${_filtro.name}'),
                            ilustracion: IlustracionCampo.vacioServicios,
                            icono: terminadosElegido
                                ? Icons.task_alt_rounded
                                : Icons.assignment_turned_in_outlined,
                            titulo: terminadosElegido
                                ? l10n.serviciosFiltroVacioTerminados
                                : l10n.serviciosFiltroVacioEnCurso,
                            detalle: terminadosElegido
                                ? l10n.serviciosFiltroVacioTerminadosDetalle
                                : l10n.serviciosFiltroVacioEnCursoDetalle,
                          ),
                        ContratosListos() => Column(
                          key: ValueKey('servicios-lista-${_filtro.name}'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final s in visibles) ...[
                              TarjetaContrato(contrato: s),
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

/// Tono e ícono de un estado del servicio: el contrato en ejecución en
/// información y el finalizado en verde. El ámbar queda para lo urgente.
(TonoEstado, IconData) estiloEstado(EstadoContrato e) => switch (e) {
  EstadoContrato.enCurso => (
    TonoEstado.info,
    Icons.assignment_turned_in_rounded,
  ),
  EstadoContrato.enReclamo => (TonoEstado.alerta, Icons.report_outlined),
  EstadoContrato.finalizado => (TonoEstado.exito, Icons.check_circle_rounded),
  EstadoContrato.rescindido => (TonoEstado.error, Icons.block_rounded),
};

/// «80 ha · Soya»: las hectáreas del servicio y su cultivo.
String hectareasYCultivo(Contrato s) =>
    [FormatoMarketplace.hectareas(s.hectareas), ?s.cultivo].join(' · ');

/// La foto decorativa del servicio: la de su cultivo o la genérica.
String fotoDelServicio(Contrato s) => s.cultivo == null
    ? ImagenesCampo.cultivoGenerico
    : ImagenesCampo.deCultivo(s.cultivo!);

/// «Soya» a partir de «soya».
String _cultivoVisible(String cultivo) =>
    cultivo.isEmpty ? cultivo : cultivo[0].toUpperCase() + cultivo.substring(1);

/// Un contrato en la lista: la tarjeta con foto y estado del catálogo
/// (`TarjetaFotoEstadoCampo`, la misma de «Mis solicitudes» del cliente y
/// de «Mis ofertas»). Arriba, la foto del cultivo, el lote, dónde queda, el
/// cultivo y las hectáreas con su ícono, y la pastilla del estado del
/// contrato; abajo, el precio acordado y el monto. Toda la tarjeta abre el
/// servicio.
class TarjetaContrato extends StatelessWidget {
  const TarjetaContrato({required this.contrato, super.key});

  final Contrato contrato;

  /// Alto del esqueleto mientras se leen los contratos.
  static const double alto = 176;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = contrato;
    final (tono, icono) = estiloEstado(s.estado);
    final hectareas = FormatoMarketplace.hectareas(s.hectareas);
    final precio = s.precioHaAcordado;
    // Lo dice el servidor (`puede_calificar_cliente`): la app no cuenta el plazo.
    final puedeCalificar = s.puedeCalificarCliente;
    final Widget? cifras = precio == null
        ? null
        : GrupoStatsCampo(
            children: [
              DatoCifraCampo(
                etiqueta: l10n.solicitudesPrecioAcordado,
                valor: FormatoMarketplace.bsNumero(precio),
                unidad: 'Bs/ha',
              ),
              DatoCifraCampo(
                etiqueta: l10n.contratoMontoAcordado,
                valor: FormatoMarketplace.bsNumero(precio * s.hectareas),
                unidad: 'Bs',
                destacado: true,
              ),
            ],
          );
    final Widget? pie = !puedeCalificar
        ? cifras
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ?cifras,
              if (cifras != null) const SizedBox(height: EspaciadoCampo.m),
              BotonPrimarioCampo(
                key: const ValueKey('tarjeta-calificar'),
                texto: l10n.inicioCalificar,
                anchoCompleto: true,
                onPressed: () => _calificar(context),
              ),
            ],
          );
    return TarjetaFotoEstadoCampo(
      foto: fotoDelServicio(s),
      titulo: s.terreno?.nombre ?? hectareasYCultivo(s),
      detalles: [
        if (s.terreno != null)
          DetalleIconoCampo(
            icono: Icons.place_outlined,
            texto: s.terreno!.ubicacion,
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
      estado: ChipEstadoMarketplace(
        etiqueta: s.estado.etiqueta,
        tono: tono,
        icono: icono,
      ),
      pie: pie,
      onTap: () async {
        final cubit = context.read<ContratosCubit>();
        await Navigator.of(context).push(
          // Tocar la tarjeta abre el trabajo sin saltar a calificar: la
          // calificación se ofrece con su propio botón.
          TransicionesCampo.detalle<void>(
            (_) => ContratoPantalla(contrato: s, calificacionOfrecida: true),
          ),
        );
        // Pudo rescindirse o calificarse desde el detalle.
        if (!cubit.isClosed) unawaited(cubit.actualizar());
      },
      etiquetaSemantica: l10n.proveedorEjecucionServicioSemantica(
        hectareas,
        s.cultivo == null ? '' : l10n.proveedorEjecucionDeCultivo(s.cultivo!),
        s.estado.etiqueta,
        '',
      ),
    );
  }

  /// Abre la calificación del cliente; «Ver el trabajo» lleva al trabajo sin
  /// volver a ofrecerla.
  Future<void> _calificar(BuildContext context) async {
    final cubit = context.read<ContratosCubit>();
    await Navigator.of(context).push(
      TransicionesCampo.detalle<void>(
        (contextoPagina) => CalificarClientePantalla(
          solicitudId: contrato.id,
          alVerTrabajo: () => Navigator.of(contextoPagina).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => ContratoPantalla(
                contrato: contrato,
                calificacionOfrecida: true,
              ),
            ),
          ),
        ),
      ),
    );
    if (!cubit.isClosed) unawaited(cubit.actualizar());
  }
}
