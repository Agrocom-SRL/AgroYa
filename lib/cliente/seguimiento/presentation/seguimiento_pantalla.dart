import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../calificar/presentation/calificar_pantalla.dart';
import '../../comun/presentation/cabecera_pagina_cliente.dart';
import '../../comun/presentation/estado_falla.dart';
import '../../comun/presentation/fila_dato.dart';
import '../../comun/presentation/linea_tiempo_solicitud.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/domain/solicitudes_repositorio.dart';
import 'chat_pantalla.dart';
import 'dialogos_contrato.dart';
import 'seguimiento_cubit.dart';

/// El contrato de un servicio adjudicado: el piloto con su contacto, el
/// precio y el monto acordados, las fechas y el chat. El cliente marca
/// «Trabajo terminado» al final, o rescinde con un motivo. Agrocom no sigue
/// la ejecución en el lote: lo operativo se acuerda en persona.
class SeguimientoPantalla extends StatelessWidget {
  const SeguimientoPantalla({
    required this.solicitudId,
    this.reloj,
    this.intervalo = const Duration(seconds: 15),
    super.key,
  });

  final String solicitudId;

  /// Reloj para decidir si el contrato ya está en ejecución; en pruebas, uno
  /// fijo.
  final DateTime Function()? reloj;

  /// Cada cuánto se vuelve a leer; `null` lo apaga.
  final Duration? intervalo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ahora = (reloj ?? DateTime.now)();
    return BlocProvider(
      create: (context) => SeguimientoCubit(
        solicitudes: context.read<SolicitudesRepositorio>(),
        solicitudId: solicitudId,
        intervalo: intervalo,
      )..cargar(),
      child: BlocBuilder<SeguimientoCubit, SeguimientoEstado>(
        builder: (context, estado) => Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CabeceraPaginaCliente(
                titulo:
                    estado.solicitud?.lote.nombre ?? l10n.seguimientoContrato,
                pastillas: [
                  if (estado.solicitud != null)
                    _pastilla(l10n, estado.solicitud!, ahora),
                ],
              ),
              Expanded(child: _cuerpo(context, l10n, estado, ahora)),
            ],
          ),
        ),
      ),
    );
  }

  static PastillaCabecera _pastilla(
    AppLocalizations l10n,
    Solicitud s,
    DateTime ahora,
  ) {
    if (s.rescindida) {
      return PastillaCabecera(
        l10n.seguimientoContratoRescindido,
        icono: Icons.cancel_outlined,
      );
    }
    if (s.estado.terminada) {
      return PastillaCabecera(
        l10n.seguimientoTrabajoTerminado,
        icono: Icons.check_circle_outline_rounded,
      );
    }
    return PastillaCabecera(
      _enEjecucion(s, ahora)
          ? l10n.seguimientoContratoEnEjecucion
          : l10n.seguimientoContratoAdjudicado,
      icono: Icons.handshake_outlined,
    );
  }

  /// En ejecución desde que el servidor lo marca o desde el día acordado.
  static bool _enEjecucion(Solicitud s, DateTime ahora) {
    if (s.estado == EstadoSolicitud.enEjecucion) return true;
    final desde = s.ventanaDesde;
    return !DateTime(desde.year, desde.month, desde.day).isAfter(ahora);
  }

  Widget _cuerpo(
    BuildContext context,
    AppLocalizations l10n,
    SeguimientoEstado estado,
    DateTime ahora,
  ) => AnimatedSwitcher(
    duration: MovimientoCampo.duracion(context, MovimientoCampo.media),
    switchInCurve: MovimientoCampo.entrada,
    child: switch (estado.fase) {
      FaseSeguimiento.cargando => const _Cargando(key: ValueKey('carga')),
      FaseSeguimiento.error => EstadoFalla(
        key: const ValueKey('error'),
        sinConexion: estado.sinConexion,
        queNoCargo: l10n.seguimientoContrato2,
        alReintentar: context.read<SeguimientoCubit>().cargar,
      ),
      FaseSeguimiento.noEncontrado => EstadoVacioMarketplace(
        key: const ValueKey('no-encontrado'),
        icono: Icons.search_off_rounded,
        titulo: l10n.seguimientoEncontramosEsteServicio,
        detalle: l10n.seguimientoVuelveSolicitudesAbreloNuevo,
      ),
      FaseSeguimiento.listo => _Contenido(
        key: const ValueKey('contenido'),
        estado: estado,
        ahora: ahora,
      ),
    },
  );
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.estado, required this.ahora, super.key});

  final SeguimientoEstado estado;
  final DateTime ahora;

  Future<void> _terminar(BuildContext context, Solicitud s) async {
    final cubit = context.read<SeguimientoCubit>();
    if (!await confirmarTrabajoTerminado(context)) return;
    if (await cubit.finalizar() && context.mounted) {
      await _calificar(context, cubit.state.solicitud ?? s);
    }
  }

  Future<void> _rescindir(BuildContext context, Solicitud s) async {
    final cubit = context.read<SeguimientoCubit>();
    final motivo = await pedirMotivoRescision(context);
    if (motivo == null) return;
    if (await cubit.rescindir(motivo) && context.mounted) {
      await _calificar(context, cubit.state.solicitud ?? s);
    }
  }

  Future<void> _calificar(BuildContext context, Solicitud s) async {
    final cubit = context.read<SeguimientoCubit>();
    if (await abrirCalificar(context, s)) await cubit.actualizar();
  }

  /// Los pasos del contrato: piloto confirmado, contrato en ejecución,
  /// trabajo terminado (lo marca el cliente) y calificación.
  static List<HitoSolicitud> _hitos(
    AppLocalizations l10n,
    Solicitud s,
    DateTime ahora,
  ) {
    final terminada = s.estado.terminada;
    final rescindida = s.rescindida;
    final enEjecucion = SeguimientoPantalla._enEjecucion(s, ahora);
    final calificada =
        s.estado == EstadoSolicitud.calificada || s.puntajeDelCliente != null;
    return [
      HitoSolicitud(
        clave: 'piloto',
        estado: EstadoHito.hecho,
        titulo: l10n.seguimientoPilotoConfirmado,
        detalle: s.nombreProveedor ?? l10n.seguimientoElPiloto,
        momento: s.momentoDe(EstadoSolicitud.adjudicada),
      ),
      HitoSolicitud(
        clave: 'contrato',
        estado: terminada || rescindida
            ? EstadoHito.hecho
            : enEjecucion
            ? EstadoHito.actual
            : EstadoHito.pendiente,
        titulo: l10n.seguimientoContratoEnEjecucion,
        detalle: l10n.seguimientoPeriodoAcordado(
          FormatoMarketplace.fechaCorta(s.ventanaDesde),
          FormatoMarketplace.fechaCorta(s.ventanaHasta),
        ),
      ),
      HitoSolicitud(
        clave: 'terminado',
        estado: terminada ? EstadoHito.hecho : EstadoHito.pendiente,
        titulo: l10n.seguimientoTrabajoTerminado,
        detalle: l10n.seguimientoLoMarcasTu,
        momento: s.momentoDe(EstadoSolicitud.finalizada),
      ),
      HitoSolicitud(
        clave: 'calificacion',
        estado: calificada ? EstadoHito.hecho : EstadoHito.pendiente,
        titulo: l10n.seguimientoCalificacionHito,
        detalle: l10n.seguimientoCuentaComoTeFue,
      ),
    ];
  }

  String? _mensajeFallo(AppLocalizations l10n) => switch (estado.fallo) {
    FalloContrato.sinConexion => l10n.seguimientoAccionSinConexion,
    FalloContrato.noPermitido => l10n.seguimientoAccionNoPermitida,
    FalloContrato.rechazada => l10n.seguimientoAccionFallo,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = estado.solicitud!;
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    final puedeActuar =
        s.estado == EstadoSolicitud.adjudicada ||
        s.estado == EstadoSolicitud.enEjecucion;
    final fallo = _mensajeFallo(l10n);
    final montoAcordado = s.montoAcordado;
    final precioAcordado = s.precioHaAcordado;
    final secundario = TipografiaCampo.cuerpoSecundario.copyWith(
      color: paleta.textoSecundario,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: context.read<SeguimientoCubit>().actualizar,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    margen,
                    EspaciadoCampo.l,
                    margen,
                    EspaciadoCampo.xl,
                  ),
                  children: [
                    if (estado.sinConexion) ...[
                      AvisoMarketplace(
                        tono: TonoAviso.alerta,
                        icono: Icons.wifi_off_rounded,
                        mensaje: l10n.seguimientoSinConexionVesUltimo,
                      ),
                      const SizedBox(height: EspaciadoCampo.l),
                    ],
                    if (fallo != null) ...[
                      Semantics(
                        liveRegion: true,
                        child: AvisoMarketplace(
                          key: const ValueKey('aviso-contrato'),
                          tono: TonoAviso.error,
                          icono: estado.fallo == FalloContrato.sinConexion
                              ? Icons.wifi_off_rounded
                              : null,
                          mensaje: fallo,
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.l),
                    ],
                    if (s.rescindida) ...[
                      AvisoMarketplace(
                        key: const ValueKey('aviso-rescision'),
                        tono: TonoAviso.alerta,
                        icono: Icons.cancel_outlined,
                        mensaje: s.rescindidaPor == RescindidaPor.cliente
                            ? l10n.seguimientoRescindidoPorTi(
                                s.motivoRescision ?? '',
                              )
                            : l10n.seguimientoRescindidoPorPiloto(
                                s.motivoRescision ?? '',
                              ),
                      ),
                      const SizedBox(height: EspaciadoCampo.l),
                    ],
                    if (s.nombreProveedor != null) ...[
                      _TarjetaPiloto(solicitud: s),
                      const SizedBox(height: EspaciadoCampo.l),
                    ],
                    if (precioAcordado != null && montoAcordado != null) ...[
                      SuperficieMarketplace(
                        resaltada: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.seguimientoMontoAcordado,
                              style: TipografiaCampo.etiqueta.copyWith(
                                color: paleta.textoSecundario,
                              ),
                            ),
                            const SizedBox(height: EspaciadoCampo.xs),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: CifraCampo(
                                key: const ValueKey('monto-acordado'),
                                valor: FormatoMarketplace.bsNumero(
                                  montoAcordado,
                                ),
                                prefijo: 'Bs',
                                estilo: TipografiaCampo.cifraGrande,
                              ),
                            ),
                            const SizedBox(height: EspaciadoCampo.xs),
                            Text(
                              l10n.seguimientoMontoAcordadoApoyo(
                                FormatoMarketplace.hectareas(s.hectareas),
                                FormatoMarketplace.bs(precioAcordado),
                              ),
                              style: secundario,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.m),
                    ],
                    SuperficieMarketplace(
                      child: ListaDatos([
                        if (precioAcordado != null)
                          FilaDato(
                            l10n.seguimientoPrecioAcordadoEtiqueta,
                            l10n.seguimientoPrecioAcordadoHa(
                              FormatoMarketplace.bs(precioAcordado),
                            ),
                          ),
                        FilaDato(
                          l10n.seguimientoHectareasSolicitadas,
                          FormatoMarketplace.hectareas(s.hectareas),
                        ),
                        FilaDato(
                          l10n.seguimientoFechas,
                          l10n.seguimientoPeriodoAcordado(
                            FormatoMarketplace.fechaCorta(s.ventanaDesde),
                            FormatoMarketplace.fechaCorta(s.ventanaHasta),
                          ),
                        ),
                      ]),
                    ),
                    if (s.estado.terminada) ...[
                      const SizedBox(height: EspaciadoCampo.l),
                      Text(
                        l10n.seguimientoTerminadoApoyo,
                        key: const ValueKey('apoyo-terminado'),
                        style: TipografiaCampo.cuerpo.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                    ],
                    if (s.calificable && s.puntajeDelCliente == null) ...[
                      const SizedBox(height: EspaciadoCampo.m),
                      BotonPrimarioCampo(
                        key: const ValueKey('calificar-piloto'),
                        anchoCompleto: true,
                        texto: l10n.seguimientoCalificarPiloto,
                        icono: Icons.star_rounded,
                        onPressed: () => _calificar(context, s),
                      ),
                    ],
                    const SizedBox(height: EspaciadoCampo.xl),
                    LineaTiempoSolicitud(hitos: _hitos(l10n, s, ahora)),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (puedeActuar)
          _BarraAcciones(
            margen: margen,
            enCurso: estado.enCurso,
            alTerminar: () => _terminar(context, s),
            alRescindir: () => _rescindir(context, s),
          ),
      ],
    );
  }
}

/// Anclada abajo: la acción principal «Trabajo terminado» y, debajo, la
/// secundaria destructiva «Rescindir contrato».
class _BarraAcciones extends StatelessWidget {
  const _BarraAcciones({
    required this.margen,
    required this.enCurso,
    required this.alTerminar,
    required this.alRescindir,
  });

  final double margen;
  final bool enCurso;
  final VoidCallback alTerminar;
  final VoidCallback alRescindir;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          margen,
          EspaciadoCampo.s,
          margen,
          EspaciadoCampo.m,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BotonPrimarioCampo(
                  key: const ValueKey('trabajo-terminado'),
                  anchoCompleto: true,
                  texto: l10n.seguimientoAccionTerminado,
                  icono: Icons.task_alt_rounded,
                  enviando: enCurso,
                  textoEnviando: l10n.envioConfirmando,
                  onPressed: enCurso ? null : alTerminar,
                ),
                const SizedBox(height: EspaciadoCampo.xs),
                TextButton(
                  key: const ValueKey('rescindir-contrato'),
                  style: TextButton.styleFrom(
                    foregroundColor: paleta.error,
                    minimumSize: const Size.fromHeight(
                      ObjetivoTactilCampo.minimo,
                    ),
                  ),
                  onPressed: enCurso ? null : alRescindir,
                  child: Text(l10n.seguimientoAccionRescindir),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El piloto elegido con su dron y su contacto, y el acceso al chat.
class _TarjetaPiloto extends StatelessWidget {
  const _TarjetaPiloto({required this.solicitud});

  final Solicitud solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final nombre = solicitud.nombreProveedor!;
    final iniciales = nombre
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    final detalle = TipografiaCampo.cuerpoSecundario.copyWith(
      color: paleta.textoSecundario,
    );
    return SuperficieMarketplace(
      radio: RadioCampo.tarjeta,
      padding: const EdgeInsets.all(EspaciadoCampo.m),
      child: _FilaPiloto(
        avatar: AvatarFoto(
          iniciales: iniciales,
          etiqueta: l10n.seguimientoFoto(nombre),
          url: solicitud.fotoProveedorUrl,
          tamano: ObjetivoTactilCampo.guantes - EspaciadoCampo.s,
        ),
        datos: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              nombre,
              style: TipografiaCampo.tituloSeccion.copyWith(
                color: paleta.texto,
              ),
            ),
            Text(l10n.seguimientoPiloto, style: detalle),
            if (solicitud.dronProveedor != null)
              Text(
                '${l10n.seguimientoDron}: ${solicitud.dronProveedor}',
                key: const ValueKey('piloto-dron'),
                style: detalle,
              ),
            if (solicitud.telefonoProveedor != null)
              Text(
                '${l10n.seguimientoContacto}: ${solicitud.telefonoProveedor}',
                key: const ValueKey('piloto-contacto'),
                style: detalle,
              ),
          ],
        ),
        // El chat es un acceso, no la acción del marketplace: va en verde
        // (regla 60/30/10). Cancelada, el chat ya no se ofrece.
        boton: solicitud.estado == EstadoSolicitud.cancelada
            ? null
            : BotonSecundarioCampo(
                key: const ValueKey('abrir-chat'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChatPantalla(solicitudId: solicitud.id),
                  ),
                ),
                icono: Icons.chat_bubble_outline_rounded,
                texto: l10n.seguimientoChat,
              ),
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
    physics: NeverScrollableScrollPhysics(),
    padding: EdgeInsets.all(EspaciadoCampo.l),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EsqueletoCampo(alto: 96, radio: RadioCampo.tarjetaCompacta),
        SizedBox(height: EspaciadoCampo.l),
        EsqueletoCampo(alto: EspaciadoCampo.xxl, ancho: 220),
        SizedBox(height: EspaciadoCampo.xl),
        EsqueletoCampo(alto: 14, radio: RadioCampo.capsula),
        SizedBox(height: EspaciadoCampo.l),
        EsqueletoCampo(alto: 160, radio: RadioCampo.tarjetaCompacta),
      ],
    ),
  );
}

/// Avatar, datos y botón en una fila; en columna con el texto muy ampliado.
class _FilaPiloto extends StatelessWidget {
  const _FilaPiloto({
    required this.avatar,
    required this.datos,
    required this.boton,
  });

  final Widget avatar;
  final Widget datos;
  final Widget? boton;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              avatar,
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(child: datos),
            ],
          ),
          if (boton != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            boton!,
          ],
        ],
      );
    }
    return Row(
      children: [
        avatar,
        const SizedBox(width: EspaciadoCampo.m),
        Expanded(child: datos),
        if (boton != null) ...[const SizedBox(width: EspaciadoCampo.s), boton!],
      ],
    );
  }
}
