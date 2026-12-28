import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart'
    show resumenFotosDron;
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/dron/presentation/abrir_dron.dart';
import 'package:agroya/operador/dron/presentation/dron_formulario_pantalla.dart';
import 'package:agroya/operador/dron/presentation/drones_cubit.dart';

/// Los drones del proveedor: el «vehículo» del marketplace, con su estado,
/// su aprobación y los ciclos de batería. Página del perfil
/// ([PaginaPerfilCampo]) que se abre desde «Mis drones»: una tarjeta con
/// foto por dron ([TarjetaDron]).
///
/// El titular los gestiona: el «+» ámbar de la cabecera registra uno y cada
/// dron `pendiente` o `rechazado` se abre para corregirlo; de los demás se
/// abren sus fotos. Con más de un dron aprobado elige con cuál oferta («Usar
/// como principal», ADR 0064). Con
/// [soloLectura] (el operador de un proveedor, que ve los drones de su equipo)
/// no hay «+» ni edición.
class DronesPantalla extends StatelessWidget {
  const DronesPantalla({this.soloLectura = false, super.key});

  final bool soloLectura;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          DronesCubit(context.read<DronesRepositorio>())..iniciar(),
      child: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return PaginaPerfilCampo(
            titulo: l10n.proveedorDronMisDrones,
            acciones: [
              if (!soloLectura)
                BotonIconoAmbarCampo(
                  key: const Key('drones-agregar'),
                  icono: Icons.add_rounded,
                  etiqueta: l10n.proveedorDronAgregar,
                  lado: ObjetivoTactilCampo.guantes,
                  onPressed: () => _abrir(context),
                ),
            ],
            cuerpo: DronesVista(soloLectura: soloLectura),
          );
        },
      ),
    );
  }
}

/// Abre el formulario de un dron nuevo o la ficha de [dron] y, al volver,
/// relee la lista.
Future<void> _abrir(BuildContext context, {Dron? dron}) async {
  final cubit = context.read<DronesCubit>();
  if (dron != null) {
    await abrirDron(context, dron);
  } else {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DronFormularioPantalla()),
    );
  }
  if (!cubit.isClosed) cubit.iniciar();
}

/// La lista de drones sobre un [DronesCubit] ya provisto.
class DronesVista extends StatelessWidget {
  const DronesVista({this.soloLectura = false, super.key});

  final bool soloLectura;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<DronesCubit, DronesEstado>(
      listenWhen: (antes, ahora) =>
          ahora is DronesListos &&
          ahora.elegido != null &&
          (antes is! DronesListos || antes.elegido != ahora.elegido),
      listener: (context, estado) {
        final elegido = (estado as DronesListos).elegido!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.proveedorDronPrincipalCambiado(elegido.modelo)),
          ),
        );
      },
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
                DronesCargando() => const EsqueletoColumnaCampo(
                  key: ValueKey('cargando'),
                  separacion: PaginaPerfilCampo.separacion,
                  hijos: [EsqueletoTarjetaDron(), EsqueletoTarjetaDron()],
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
                    ilustracion: IlustracionCampo.vacioDrones,
                    titulo: l10n.proveedorDronTodaviaRegistrasteDrones,
                    detalle: soloLectura
                        ? l10n.proveedorDronSinDronAprobadoLlegan
                        : l10n.proveedorDronAgregaTuPrimero,
                    etiquetaAccion: soloLectura
                        ? null
                        : l10n.proveedorDronAgregarPrimero,
                    alAccion: soloLectura ? null : () => _abrir(context),
                  ),
                DronesListos(
                  :final drones,
                  :final puedeElegir,
                  :final cambiandoA,
                  :final falla,
                ) =>
                  Column(
                    key: const ValueKey('lista'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (puedeElegir && !soloLectura) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: EspaciadoCampo.xs,
                          ),
                          child: Text(
                            l10n.proveedorDronPrincipalExplicacion,
                            key: const Key('drones-principal-explicacion'),
                            style: EscalaPaginaCampo.secundario(context),
                          ),
                        ),
                        const SizedBox(height: PaginaPerfilCampo.separacion),
                      ],
                      for (final d in drones) ...[
                        TarjetaDron(
                          dron: d,
                          // Los demás siguen ofertando con el principal.
                          soloEsteEnRevision:
                              d.aprobacion == EstadoAprobacion.pendiente &&
                              drones.any((otro) => otro.principal),
                          cambiando: cambiandoA == d.id,
                          falla: falla?.$1 == d.id ? falla!.$2 : null,
                          ofrecerPrincipal:
                              puedeElegir &&
                              !soloLectura &&
                              d.aprobacion.habilitado &&
                              !d.principal,
                          alElegirPrincipal: cambiandoA == null
                              ? () => context
                                    .read<DronesCubit>()
                                    .elegirPrincipal(d.id)
                              : null,
                          alAbrir: soloLectura
                              ? null
                              : () => _abrir(context, dron: d),
                        ),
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
/// ([ImagenesCampo.deDron], decorativa) con la pastilla de su
/// disponibilidad si está aprobado; abajo
/// el modelo, matrícula, propiedad y tanque, la aprobación si falta, el
/// resumen de sus fotos en revisión y cuánta batería le queda de vida útil.
class TarjetaDron extends StatelessWidget {
  const TarjetaDron({
    required this.dron,
    this.alAbrir,
    this.soloEsteEnRevision = false,
    this.ofrecerPrincipal = false,
    this.alElegirPrincipal,
    this.cambiando = false,
    this.falla,
    super.key,
  });

  final Dron dron;

  /// En revisión mientras la cuenta oferta con otro: se aclara que no bloquea.
  final bool soloEsteEnRevision;

  /// Muestra «Usar como principal» (ADR 0064).
  final bool ofrecerPrincipal;

  /// `null` mientras se cambia a otro dron.
  final VoidCallback? alElegirPrincipal;

  /// El servidor todavía no responde al cambio a este dron.
  final bool cambiando;

  /// Por qué no se pudo elegir este dron.
  final FallaPrincipal? falla;

  /// Abre la ficha del dron: el formulario si se corrige o, si no, sus fotos
  /// (también con el dron aprobado, ADR 0063). Sin él, solo lectura.
  final VoidCallback? alAbrir;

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
        borderRadius: BorderRadius.circular(RadioCampo.cuadro),
        side: context.bordePerfil,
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
                // Sin aprobar no está disponible para nada: solo se dice su
                // revisión, abajo.
                if (dron.aprobacion.habilitado)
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
                  FormatoMarketplace.litros(dron.capacidadLitros),
                  style: secundario,
                ),
                // El estado de revisión siempre se dice: pendiente, aprobado o
                // rechazado (con su motivo).
                const SizedBox(height: EspaciadoCampo.m),
                Wrap(
                  spacing: EspaciadoCampo.s,
                  runSpacing: EspaciadoCampo.s,
                  children: [
                    if (dron.principal)
                      ChipEstadoMarketplace(
                        key: Key('dron-principal-${dron.id}'),
                        etiqueta: l10n.proveedorDronPrincipal,
                        etiquetaSemantica: l10n.proveedorDronPrincipalSemantica,
                        tono: TonoEstado.marca,
                        icono: Icons.star_rounded,
                      ),
                    ChipEstadoMarketplace(
                      key: const Key('dron-estado-aprobacion'),
                      etiqueta: dron.aprobacion.etiqueta,
                      tono: tonoAprobacion,
                      icono: iconoAprobacion,
                    ),
                  ],
                ),
                if (soloEsteEnRevision) ...[
                  const SizedBox(height: EspaciadoCampo.s),
                  Text(
                    l10n.proveedorDronSoloEsteEnRevision,
                    key: const Key('dron-solo-este-en-revision'),
                    style: secundario,
                  ),
                ],
                if (dron.motivoEstado != null &&
                    !dron.aprobacion.habilitado &&
                    dron.aprobacion != EstadoAprobacion.pendiente) ...[
                  const SizedBox(height: EspaciadoCampo.s),
                  Text(
                    dron.aprobacion == EstadoAprobacion.rechazado
                        ? l10n.proveedorDronMotivoRechazo(dron.motivoEstado!)
                        : l10n.proveedorDronMotivo(dron.motivoEstado!),
                    key: const Key('dron-motivo'),
                    style: secundario.copyWith(color: paleta.texto),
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
                                  style: TipografiaCampo.metadato.copyWith(
                                    color: paleta.textoSecundario,
                                  ),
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
                if (falla != null) ...[
                  const SizedBox(height: EspaciadoCampo.l),
                  Semantics(
                    liveRegion: true,
                    child: AvisoMarketplace(
                      key: const Key('dron-principal-falla'),
                      mensaje: _textoFalla(l10n, falla!),
                      tono: TonoAviso.error,
                    ),
                  ),
                ],
                if (ofrecerPrincipal) ...[
                  const SizedBox(height: EspaciadoCampo.l),
                  BotonSecundarioCampo(
                    key: Key('dron-usar-principal-${dron.id}'),
                    enAcento: true,
                    icono: Icons.star_outline_rounded,
                    texto: l10n.proveedorDronUsarPrincipal,
                    anchoCompleto: true,
                    enviando: cambiando,
                    textoEnviando: l10n.proveedorDronCambiandoPrincipal,
                    onPressed: alElegirPrincipal,
                  ),
                ],
                if (alAbrir != null) ...[
                  const SizedBox(height: EspaciadoCampo.l),
                  if (dronSeCorrige(dron))
                    BotonSecundarioCampo(
                      key: Key('dron-corregir-${dron.id}'),
                      icono: dron.aprobacion == EstadoAprobacion.rechazado
                          ? Icons.edit_note_rounded
                          : Icons.edit_outlined,
                      texto: dron.aprobacion == EstadoAprobacion.rechazado
                          ? l10n.proveedorDronCorregirReenviar
                          : l10n.proveedorDronEditar,
                      anchoCompleto: true,
                      onPressed: alAbrir,
                    )
                  else
                    BotonSecundarioCampo(
                      key: Key('dron-fotos-${dron.id}'),
                      icono: Icons.photo_library_outlined,
                      texto: l10n.proveedorDronVerFotos,
                      anchoCompleto: true,
                      onPressed: alAbrir,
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

String _textoFalla(AppLocalizations l10n, FallaPrincipal falla) =>
    switch (falla) {
      FallaPrincipal.noAprobado => l10n.proveedorDronPrincipalNoAprobado,
      FallaPrincipal.enOtroEquipo => l10n.proveedorDronPrincipalEnOtroEquipo,
      FallaPrincipal.cuentaNoDisponible =>
        l10n.proveedorDronPrincipalCuentaNoDisponible,
      FallaPrincipal.noEncontrado => l10n.proveedorDronPrincipalNoEncontrado,
      FallaPrincipal.soloTitular => l10n.proveedorDronPrincipalSoloTitular,
      FallaPrincipal.sinRed => l10n.proveedorDronPrincipalSinRed,
      FallaPrincipal.otra => l10n.proveedorDronPrincipalError,
    };

/// Cuántas fotos del dron hay en cada estado de revisión, y el motivo de las
/// que un administrador rechazó (para volver a subirlas).
class _ResumenFotos extends StatelessWidget {
  const _ResumenFotos({required this.fotos});

  final List<FotoDelDron> fotos;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final estilo = EscalaPaginaCampo.secundario(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(resumenFotosDron(l10n, fotos), style: estilo),
        for (final (i, f) in fotos.indexed)
          if (f.estado == EstadoFotoDron.rechazada && f.motivo != null)
            Padding(
              padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
              child: Text(
                '${l10n.proveedorDronFotoNumero(i + 1)}: ${f.motivo}',
                style: estilo,
              ),
            ),
      ],
    );
  }
}
