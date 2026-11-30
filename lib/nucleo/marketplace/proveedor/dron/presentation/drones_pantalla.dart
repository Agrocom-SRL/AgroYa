import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/imagenes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tema_campo.dart';
import '../../../../ui/tipografia_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../dominio/dominio.dart';
import '../../../ui/marketplace_ui.dart';
import '../domain/drones_repositorio.dart';
import 'drones_cubit.dart';

/// Los drones del proveedor: el «vehículo» del marketplace, con su estado,
/// su aprobación y los ciclos de batería. Página del perfil
/// ([PaginaPerfilCampo]) que se abre desde «Mis drones»: una tarjeta con
/// foto por dron ([TarjetaDron]).
class DronesPantalla extends StatelessWidget {
  const DronesPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          DronesCubit(context.read<DronesRepositorio>())..iniciar(),
      child: PaginaPerfilCampo(
        titulo: AppLocalizations.of(context).proveedorDronMisDrones,
        cuerpo: const DronesVista(),
      ),
    );
  }
}

/// La lista de drones sobre un [DronesCubit] ya provisto.
class DronesVista extends StatelessWidget {
  const DronesVista({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<DronesCubit, DronesEstado>(
      builder: (context, estado) {
        final subtitulo = switch (estado) {
          DronesListos(:final drones) when drones.isNotEmpty =>
            drones.length == 1
                ? l10n.proveedorDronDronRegistrado
                : l10n.proveedorDronDronesRegistrados(drones.length),
          _ => null,
        };
        return ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            if (subtitulo != null) ...[
              Padding(
                padding: const EdgeInsets.only(left: EspaciadoCampo.xs),
                child: Text(
                  subtitulo,
                  style: EscalaPaginaCampo.rotuloGrupo(context),
                ),
              ),
              const SizedBox(height: EspaciadoCampo.s),
            ],
            AnimatedSwitcher(
              duration: MovimientoCampo.duracion(
                context,
                MovimientoCampo.media,
              ),
              switchInCurve: MovimientoCampo.entrada,
              switchOutCurve: MovimientoCampo.salida,
              layoutBuilder: (actual, anteriores) => Stack(
                alignment: Alignment.topCenter,
                children: [...anteriores, ?actual],
              ),
              child: switch (estado) {
                DronesCargando() => const Column(
                  key: ValueKey('cargando'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EsqueletoCampo(
                      alto: 300,
                      radio: RadioCampo.tarjetaCompacta,
                    ),
                    SizedBox(height: PaginaPerfilCampo.separacion),
                    EsqueletoCampo(
                      alto: 300,
                      radio: RadioCampo.tarjetaCompacta,
                    ),
                  ],
                ),
                DronesError() => EstadoErrorMarketplace(
                  key: const ValueKey('error'),
                  titulo: l10n.proveedorDronPudimosCargarTusDrones,
                  detalle: l10n.proveedorDronRevisaConexionVolveIntentar,
                  onReintentar: context.read<DronesCubit>().iniciar,
                ),
                DronesListos(:final drones) when drones.isEmpty =>
                  EstadoVacioMarketplace(
                    key: const ValueKey('vacio'),
                    icono: Icons.flight_outlined,
                    titulo: l10n.proveedorDronTodaviaRegistrasteDrones,
                    detalle: l10n.proveedorDronSinDronAprobadoLlegan,
                  ),
                DronesListos(:final drones) => Column(
                  key: const ValueKey('lista'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final d in drones) ...[
                      TarjetaDron(dron: d),
                      const SizedBox(height: PaginaPerfilCampo.separacion),
                    ],
                  ],
                ),
              },
            ),
          ],
        );
      },
    );
  }
}

/// Un dron como tarjeta con foto: arriba la foto de referencia del modelo
/// ([ImagenesCampo.deDron], decorativa) con la pastilla de su estado; abajo
/// el modelo, matrícula, propiedad y tanque, la aprobación si falta, el
/// resumen de sus fotos en revisión y cuánta batería le queda de vida útil.
class TarjetaDron extends StatelessWidget {
  const TarjetaDron({required this.dron, super.key});

  final Dron dron;

  /// Alto de la foto.
  static const double altoFoto = 132;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final (tono, icono) = switch (dron.estado) {
      EstadoDron.disponible => (TonoEstado.exito, Icons.check_circle_rounded),
      EstadoDron.enServicio => (TonoEstado.info, Icons.flight_takeoff_rounded),
      EstadoDron.mantenimiento => (TonoEstado.alerta, Icons.build_rounded),
    };
    final (tonoAprobacion, iconoAprobacion) = switch (dron.aprobacion) {
      EstadoAprobacion.aprobado => (TonoEstado.exito, Icons.verified_rounded),
      EstadoAprobacion.pendiente => (
        TonoEstado.info,
        Icons.hourglass_top_rounded,
      ),
      EstadoAprobacion.suspendido => (
        TonoEstado.alerta,
        Icons.pause_circle_outline_rounded,
      ),
      EstadoAprobacion.rechazado => (TonoEstado.error, Icons.cancel_outlined),
    };
    final porcentaje = (dron.desgasteBateria * 100).round();
    final colorBateria = dron.bateriaPorAgotarse
        ? paleta.alerta
        : paleta.acentoTexto;
    final secundario = EscalaPaginaCampo.secundario(context);
    return Material(
      key: ValueKey('dron-${dron.id}'),
      color: paleta.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
        side: context.bordeTarjetaCompacta,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: altoFoto,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: ImagenRedCampo(
                    referencia: ImagenesCampo.deDron(dron.modelo),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(EspaciadoCampo.m),
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: ChipEstadoMarketplace(
                      etiqueta: dron.estado.etiqueta,
                      tono: tono,
                      icono: icono,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    dron.modelo,
                    style: EscalaPaginaCampo.tituloSeccion(context),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.xs),
                Text(
                  '${dron.matricula} · ${dron.propiedad.etiqueta} · '
                  '${FormatoMarketplace.litros(dron.capacidadLitros)}',
                  style: secundario,
                ),
                // Aprobado es lo esperado: solo se dice cuando no lo está.
                if (!dron.aprobacion.habilitado) ...[
                  const SizedBox(height: EspaciadoCampo.m),
                  ChipEstadoMarketplace(
                    etiqueta: dron.aprobacion.etiqueta,
                    tono: tonoAprobacion,
                    icono: iconoAprobacion,
                  ),
                ],
                if (dron.fotos.isNotEmpty) ...[
                  const SizedBox(height: EspaciadoCampo.m),
                  _ResumenFotos(fotos: dron.fotos),
                ],
                const SizedBox(height: EspaciadoCampo.l),
                Semantics(
                  container: true,
                  label: l10n.proveedorDronBateriaCiclosPorCiento(
                    dron.ciclosBateria,
                    dron.cicloMaximoBateria,
                    porcentaje,
                  ),
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // `Wrap` y no `Row`: con texto grande la cifra baja de
                      // renglón en vez de desbordar.
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: EspaciadoCampo.m,
                        children: [
                          Text(
                            l10n.proveedorDronCiclosBateria,
                            style: EscalaPaginaCampo.rotuloGrupo(context),
                          ),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${dron.ciclosBateria}',
                                  style: TipografiaCampo.cifraMedia.copyWith(
                                    color: paleta.texto,
                                  ),
                                ),
                                TextSpan(
                                  text: l10n.proveedorDronDe(
                                    dron.cicloMaximoBateria,
                                  ),
                                  style: TipografiaCampo.cifraSecundaria
                                      .copyWith(color: paleta.textoSecundario),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: EspaciadoCampo.s),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(RadioCampo.capsula),
                        child: LinearProgressIndicator(
                          value: dron.desgasteBateria,
                          minHeight: EspaciadoCampo.s,
                          backgroundColor: paleta.acentoContenedor,
                          color: colorBateria,
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.s),
                      if (dron.bateriaPorAgotarse)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.battery_alert_rounded,
                              size: 20,
                              color: paleta.alerta,
                            ),
                            const SizedBox(width: EspaciadoCampo.s),
                            Expanded(
                              child: Text(
                                dron.ciclosRestantes == 0
                                    ? l10n.proveedorDronBateriaCumplioVidaUtil
                                    : l10n.proveedorDronQuedanCiclosPlanificaRecambio(
                                        dron.ciclosRestantes,
                                      ),
                                style: secundario.copyWith(color: paleta.texto),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          l10n.proveedorDronQuedanCiclosVidaUtil(
                            dron.ciclosRestantes,
                          ),
                          style: secundario,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuántas fotos del dron hay en cada estado de revisión, y el motivo de las
/// que un administrador rechazó (para volver a subirlas).
class _ResumenFotos extends StatelessWidget {
  const _ResumenFotos({required this.fotos});

  final List<FotoDelDron> fotos;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final estilo = EscalaPaginaCampo.secundario(context);
    final partes = <String>[];
    for (final e in EstadoFotoDron.values) {
      final n = fotos.where((f) => f.estado == e).length;
      if (n > 0) {
        partes.add(
          '$n ${e.etiqueta.toLowerCase()}'
          '${e == EstadoFotoDron.aprobada && n > 1
              ? 's'
              : e == EstadoFotoDron.rechazada && n > 1
              ? 's'
              : ''}',
        );
      }
    }
    final rechazadas = [
      for (final f in fotos)
        if (f.estado == EstadoFotoDron.rechazada && f.motivo != null)
          '${f.tipo.replaceAll('_', ' ')}: ${f.motivo}',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.proveedorDronFotos(partes.join(' · ')), style: estilo),
        for (final r in rechazadas)
          Padding(
            padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
            child: Text(r, style: estilo),
          ),
      ],
    );
  }
}
