import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/contenido_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/documentos/presentation/documentos_campo.dart'
    show ladoTactilDocumentos;
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion, EstadoFotoDron, FotoDelDron;
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// La raíz de la app mientras a la persona le falte algo por hacer para
/// operar (ADR 0060, fase 2; ADR 0058): muestra [EstadoCuentaPantalla] y,
/// cuando ya no falta nada (aprobada, o en revisión con todo enviado), el
/// inicio de su app ([child]). Ofertar o publicar lo frena el servidor, no
/// esta puerta. Lee el único [EstadoCuentaCubit] de la app, que se relee
/// solo cuando la cuenta cambia y al volver a primer plano. Sin cubit (la
/// demo sin cuenta) o si la primera lectura falla, deja pasar.
class PuertaAprobacion extends StatelessWidget {
  const PuertaAprobacion({
    required this.cubit,
    required this.child,
    this.siAprobada,
    super.key,
  });

  final EstadoCuentaCubit? cubit;
  final Widget child;

  /// Envuelve al [child] solo con la cuenta aprobada (p. ej. el aviso de
  /// permisos de las alertas del operador, ADR 0036).
  final Widget Function(Widget child)? siAprobada;

  @override
  Widget build(BuildContext context) {
    final cubit = this.cubit;
    if (cubit == null) return child;
    return BlocProvider.value(
      value: cubit,
      child: BlocBuilder<EstadoCuentaCubit, EstadoCuenta>(
        builder: (context, estado) {
          if (estado.lectura == LecturaEstadoCuenta.sinLeer) {
            return const _Cargando();
          }
          if (estado.faltaAlgoParaOperar) return const EstadoCuentaPantalla();
          return estado.aprobada && siAprobada != null
              ? siAprobada!(child)
              : child;
        },
      ),
    );
  }
}

/// La carga con la forma de la página: la cabecera verde y la tarjeta del
/// estado, sin un indicador suelto.
class _Cargando extends StatelessWidget {
  const _Cargando({this.conVolver = false});

  final bool conVolver;

  @override
  Widget build(BuildContext context) => PaginaPerfilCampo(
    titulo: AppLocalizations.of(context).cuentaEstadoTitulo,
    conVolver: conVolver,
    cuerpo: ListView(
      key: const Key('cuenta-cargando'),
      padding: PaginaPerfilCampo.relleno,
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        EsqueletoColumnaCampo(
          separacion: PaginaPerfilCampo.separacion,
          hijos: [
            EsqueletoTarjetaDocumento(),
            EsqueletoGrupoFilasCampo(filas: 3),
          ],
        ),
      ],
    ),
  );
}

/// El estado de la cuenta como página completa, igual en las dos apps
/// (ADR 0060, fase 2). Todo lo dice el servidor por el [EstadoCuentaCubit]:
///
/// - Tarjeta de estado: pastilla con ícono y texto (no solo color), título
///   y qué significa y, mientras la cuenta está pendiente, el paso a paso
///   (registro, documentos, revisión) con el paso en curso.
/// - El motivo de un rechazo o una suspensión y el de la espera, si los hay.
/// - «Qué falta»: una fila tocable por cada requisito (cada documento por
///   subir, con el motivo si se rechazó, o registrar un dron) que lleva a donde se completa (lo decide la
///   app con su [ContenidoEstadoCuenta]); los documentos ya enviados figuran
///   como «en revisión» y no se tocan. Si no falta nada y la cuenta no está
///   aprobada, lo dice claro: la oficina la está revisando.
/// - «Por qué todavía no puedes ofertar» (solo el operador aprobado): los
///   motivos de `aptitud`, cada uno con su acción (ADR 0064).
/// - «Tus drones» (solo el operador): cada dron con su estado y sus fotos.
///   Sin fotos es un aviso, no un requisito (ADR 0063).
/// - Al pie, solo tras un rechazo y si la app lo admite, «Volver a enviar a
///   revisión».
///
/// Al volver de completar un requisito se relee el estado; también al tirar
/// hacia abajo y cuando el servidor avisa un cambio de la cuenta.
class EstadoCuentaPantalla extends StatefulWidget {
  const EstadoCuentaPantalla({this.conVolver = false, super.key});

  /// Con flecha de volver: abierta encima de otra pantalla ([abrir]).
  final bool conVolver;

  /// Abre el Estado de cuenta encima de la pantalla actual (p. ej. al
  /// intentar ofertar con la cuenta en revisión, o desde el Perfil). Lee el
  /// estado con el `EstadoCuentaRepositorio` de la app.
  static Future<void> abrir(BuildContext context) {
    final repo = context.read<EstadoCuentaRepositorio>();
    final bus = context.read<BusDeCambios?>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => EstadoCuentaCubit(
            repo,
            alActualizar: bus?.cuentaActualizada,
            alVolverAPrimerPlano: bus?.alVolverAPrimerPlano,
          )..cargar(),
          child: const EstadoCuentaPantalla(conVolver: true),
        ),
      ),
    );
  }

  @override
  State<EstadoCuentaPantalla> createState() => _EstadoCuentaPantallaState();
}

class _EstadoCuentaPantallaState extends State<EstadoCuentaPantalla> {
  bool _reenviando = false;

  /// Por qué falló el último intento de reenviar.
  String? _aviso;

  Future<void> _reenviar(
    Future<void> Function(BuildContext) reenviar,
    AppLocalizations l10n,
  ) async {
    if (_reenviando) return;
    final cubit = context.read<EstadoCuentaCubit>();
    setState(() {
      _reenviando = true;
      _aviso = null;
    });
    String? aviso;
    try {
      await reenviar(context);
      await cubit.cargar();
    } on SinConexion {
      aviso = l10n.cuentaSinRed;
    } on OperacionRechazada catch (e) {
      aviso = e.mensaje;
    } on Object {
      aviso = l10n.cuentaErrorDetalle;
    }
    if (!mounted) return;
    setState(() {
      _reenviando = false;
      _aviso = aviso;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.watch<EstadoCuentaCubit>();
    final cuenta = cubit.state;
    switch (cuenta.lectura) {
      case LecturaEstadoCuenta.sinLeer:
        return _Cargando(conVolver: widget.conVolver);
      case LecturaEstadoCuenta.sinRed || LecturaEstadoCuenta.fallida:
        final sinRed = cuenta.lectura == LecturaEstadoCuenta.sinRed;
        return PaginaPerfilCampo(
          titulo: l10n.cuentaEstadoTitulo,
          conVolver: widget.conVolver,
          cuerpo: EstadoErrorMarketplace(
            titulo: l10n.cuentaErrorCarga,
            detalle: sinRed ? l10n.cuentaSinRed : l10n.cuentaErrorDetalle,
            sinConexion: sinRed,
            onReintentar: cubit.reintentar,
          ),
        );
      case LecturaEstadoCuenta.leida:
        break;
    }
    final contenido = context.read<ConfiguracionDeApp?>()?.estadoCuenta;
    final reenviar = contenido?.reenviarARevision;
    final lado = ladoTactilDocumentos(context);
    final Widget? pie = cuenta.debeCorregir && reenviar != null
        ? ConstrainedBox(
            constraints: BoxConstraints(minHeight: lado),
            child: BotonPrimarioCampo(
              key: const Key('cuenta-reenviar'),
              texto: l10n.cuentaReenviar,
              anchoCompleto: true,
              enviando: _reenviando,
              textoEnviando: l10n.envioReenviando,
              onPressed: () => _reenviar(reenviar, l10n),
            ),
          )
        : null;

    Future<void> abrir(String requisito) async {
      await contenido?.abrirRequisito(context, requisito);
      await cubit.cargar();
    }

    final abrirDron = contenido?.abrirDron;
    final sinFotos = {for (final d in cuenta.dronesSinFotos) d.id};
    final conocidos = cuenta.dronesDeLaCuenta;
    final drones = conocidos ?? const <DronDeCuenta>[];
    // Sin los drones a la mano, el paso del servidor igual se dice.
    final pasoDron = conocidos == null ? cuenta.siguientePaso : null;
    // «No te falta nada» solo si de verdad no hay nada que decir abajo.
    final nadaFalta =
        !cuenta.hayAlgoPorHacer &&
        !cuenta.faltanFotosDelDron &&
        !cuenta.sinEquipoApto;
    final enviados = [
      ...cuenta.enviadosEnRevision,
      if (pasoDron == RequisitoCuenta.esperarRevisionDron) pasoDron!,
    ];

    return PaginaPerfilCampo(
      titulo: l10n.cuentaEstadoTitulo,
      conVolver: widget.conVolver,
      pie: pie,
      cuerpo: RefreshIndicator(
        onRefresh: cubit.cargar,
        child: ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            _TarjetaEstado(cuenta: cuenta),
            if (cuenta.motivo != null &&
                cuenta.aprobacion != EstadoAprobacion.pendiente) ...[
              const SizedBox(height: EspaciadoCampo.m),
              AvisoMarketplace(
                key: const Key('cuenta-motivo'),
                mensaje: l10n.cuentaMotivo(cuenta.motivo!),
                tono: TonoAviso.alerta,
              ),
            ],
            if (cuenta.enEspera) ...[
              const SizedBox(height: EspaciadoCampo.m),
              AvisoMarketplace(
                key: const Key('cuenta-espera'),
                mensaje: [
                  l10n.cuentaEsperaTitulo,
                  if (cuenta.motivoEspera != null)
                    l10n.cuentaEsperaMotivo(cuenta.motivoEspera!),
                ].join('. '),
                tono: TonoAviso.alerta,
                icono: Icons.hourglass_top_rounded,
              ),
            ],
            if (_aviso != null) ...[
              const SizedBox(height: EspaciadoCampo.m),
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  mensaje: _aviso!,
                  tono: TonoAviso.error,
                ),
              ),
            ],
            if (cuenta.motivosNoApto.isNotEmpty) ...[
              const SizedBox(height: PaginaPerfilCampo.separacion),
              GrupoFilasCampo(
                key: const Key('cuenta-no-apto'),
                titulo: l10n.estadoCuentaNoAptoTitulo,
                filas: [
                  for (final motivo in cuenta.motivosNoApto)
                    _filaNoApto(l10n, motivo, contenido == null ? null : abrir),
                ],
              ),
            ],
            if (nadaFalta ||
                cuenta.requisitos.isNotEmpty ||
                enviados.isNotEmpty) ...[
              const SizedBox(height: PaginaPerfilCampo.separacion),
              GrupoFilasCampo(
                key: const Key('cuenta-que-falta'),
                titulo: l10n.cuentaQueFalta,
                filas: [
                  for (final requisito in cuenta.requisitos)
                    FilaAjusteCampo(
                      clave: Key('cuenta-falta-$requisito'),
                      accionRequerida: true,
                      icono: iconoRequisitoCuenta(requisito),
                      titulo: etiquetaRequisitoCuenta(l10n, requisito),
                      detalle: switch (requisito) {
                        RequisitoCuenta.registrarDron =>
                          l10n.cuentaFaltaDronDetalle,
                        _ when cuenta.rechazos[requisito] != null =>
                          l10n.estadoCuentaRechazadoDetalle(
                            _sinPuntoFinal(cuenta.rechazos[requisito]!),
                          ),
                        _ when cuenta.rechazos.containsKey(requisito) =>
                          l10n.estadoCuentaRechazadoSinMotivo,
                        _ => l10n.cuentaFaltaDocumentoDetalle,
                      },
                      alToque: contenido == null
                          ? null
                          : () => abrir(requisito),
                    ),
                  for (final documento in enviados)
                    FilaAjusteCampo(
                      clave: Key('cuenta-enviado-$documento'),
                      icono: iconoRequisitoCuenta(documento),
                      titulo: etiquetaRequisitoCuenta(l10n, documento),
                      detalle: l10n.estadoCuentaEnviadoDetalle,
                      trailing: Icon(
                        Icons.hourglass_top_rounded,
                        color: context.paleta.textoSecundario,
                      ),
                    ),
                  if (nadaFalta)
                    FilaAjusteCampo(
                      clave: const Key('cuenta-nada-falta'),
                      icono: Icons.task_alt_rounded,
                      titulo: cuenta.aprobada
                          ? l10n.estadoCuentaNadaFalta
                          : l10n.estadoCuentaNadaPorAhora,
                      detalle: switch (cuenta.aprobacion) {
                        EstadoAprobacion.aprobado => null,
                        EstadoAprobacion.pendiente =>
                          l10n.estadoCuentaNadaPorAhoraDetalle,
                        _ => l10n.estadoCuentaSinDocumentosPendientes,
                      },
                    ),
                ],
              ),
            ],
            if (drones.isNotEmpty ||
                pasoDron == RequisitoCuenta.subirFotosDron) ...[
              const SizedBox(height: PaginaPerfilCampo.separacion),
              GrupoFilasCampo(
                key: const Key('cuenta-drones'),
                titulo: l10n.estadoCuentaTusDrones,
                filas: [
                  for (final dron in drones)
                    FilaAjusteCampo(
                      clave: Key('cuenta-dron-${dron.id}'),
                      accionRequerida:
                          dron.aprobacion == EstadoAprobacion.rechazado,
                      icono: Icons.flight_rounded,
                      titulo: dron.nombre,
                      detalle: _detalleDron(
                        l10n,
                        dron,
                        sinFotos: sinFotos.contains(dron.id),
                        // Los demás drones no dependen de esta revisión.
                        soloEste: cuenta.aprobada && !cuenta.sinEquipoApto,
                      ),
                      alToque: abrirDron == null
                          ? null
                          : () async {
                              final detalle = dron.detalle;
                              // Sin su detalle, «Mis drones» lo muestra.
                              if (detalle == null) {
                                return abrir(RequisitoCuenta.misDrones);
                              }
                              await abrirDron(context, detalle);
                              await cubit.cargar();
                            },
                    ),
                  if (pasoDron == RequisitoCuenta.subirFotosDron)
                    FilaAjusteCampo(
                      clave: const Key('cuenta-fotos-dron'),
                      icono: iconoRequisitoCuenta(pasoDron!),
                      titulo: etiquetaRequisitoCuenta(l10n, pasoDron),
                      detalle: l10n.cuentaFaltanFotosDronDetalle,
                      alToque: contenido == null ? null : () => abrir(pasoDron),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Un motivo por el que hoy no puede ofertar, con a dónde lleva
  /// resolverlo; sin acción si solo queda esperar a la oficina.
  static Widget _filaNoApto(
    AppLocalizations l10n,
    String motivo,
    Future<void> Function(String requisito)? abrir,
  ) {
    final (icono, destino) = switch (motivo) {
      MotivoNoApto.proveedorNoAprobado ||
      MotivoNoApto.operadorNoAprobado ||
      MotivoNoApto.documentosIncompletos => (Icons.hourglass_top_rounded, null),
      MotivoNoApto.dronNoAprobado => (
        Icons.flight_rounded,
        RequisitoCuenta.misDrones,
      ),
      MotivoNoApto.sinDron => (
        Icons.flight_rounded,
        RequisitoCuenta.registrarDron,
      ),
      _ => (Icons.support_agent_rounded, RequisitoCuenta.soporte),
    };
    return FilaAjusteCampo(
      clave: Key('cuenta-no-apto-$motivo'),
      accionRequerida: destino != null,
      icono: icono,
      titulo: textoNoApto(l10n, motivo),
      alToque: destino == null || abrir == null ? null : () => abrir(destino),
    );
  }

  /// El estado del dron, el motivo si se rechazó y sus fotos por estado.
  static String _detalleDron(
    AppLocalizations l10n,
    DronDeCuenta dron, {
    required bool sinFotos,
    required bool soloEste,
  }) {
    final motivo = dron.motivo;
    final fotos = dron.detalle?.fotos ?? const <FotoDelDron>[];
    return [
      if (dron.principal) l10n.proveedorDronPrincipal,
      switch (dron.aprobacion) {
        EstadoAprobacion.rechazado when motivo != null =>
          l10n.estadoCuentaDronRechazadoMotivo(_sinPuntoFinal(motivo)),
        EstadoAprobacion.rechazado => l10n.estadoCuentaDronRechazado,
        EstadoAprobacion.pendiente when soloEste =>
          l10n.estadoCuentaDronEnRevision,
        final otra => otra.etiqueta,
      },
      if (fotos.isNotEmpty) resumenFotosDron(l10n, fotos),
      // Con el dron sin aprobar lo que frena es la revisión, no las fotos.
      if (sinFotos)
        dron.aprobacion.habilitado
            ? l10n.estadoCuentaDronSinFotosNoImpide
            : l10n.estadoCuentaDronSinFotos,
    ].join('. ');
  }
}

/// La pastilla, el título, qué significa y el paso a paso.
class _TarjetaEstado extends StatelessWidget {
  const _TarjetaEstado({required this.cuenta});

  final EstadoCuenta cuenta;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final faltan = cuenta.hayAlgoPorHacer;
    final (
      titulo,
      detalle,
      icono,
      tono,
      pastilla,
    ) = switch (cuenta.aprobacion) {
      EstadoAprobacion.pendiente when faltan => (
        l10n.cuentaTerminaRegistroTitulo,
        l10n.estadoCuentaTerminaRegistroDetalle,
        Icons.upload_file_rounded,
        TonoEstado.neutro,
        l10n.estadoCuentaPastillaFaltaAlgo,
      ),
      EstadoAprobacion.rechazado => (
        l10n.cuentaRechazadaTitulo,
        l10n.estadoCuentaRechazadaDetalle,
        Icons.cancel_outlined,
        TonoEstado.error,
        l10n.perfilEstadoRechazado,
      ),
      EstadoAprobacion.suspendido => (
        l10n.cuentaSuspendidaTitulo,
        l10n.estadoCuentaSuspendidaDetalle,
        Icons.pause_circle_outline_rounded,
        TonoEstado.alerta,
        l10n.perfilEstadoSuspendido,
      ),
      EstadoAprobacion.aprobado => (
        l10n.estadoCuentaAprobadaTitulo,
        cuenta.sinEquipoApto
            ? l10n.estadoCuentaNoAptoDetalle
            : l10n.estadoCuentaAprobadaDetalle,
        Icons.verified_outlined,
        TonoEstado.exito,
        l10n.perfilEstadoAprobado,
      ),
      // Pendiente con todo enviado (o sin dato): la revisa la oficina.
      _ => (
        l10n.cuentaEnRevisionTitulo,
        l10n.estadoCuentaEnRevisionOficinaDetalle,
        Icons.hourglass_top_rounded,
        TonoEstado.info,
        l10n.perfilEstadoEnRevision,
      ),
    };
    // El paso a paso solo mientras la cuenta espera: con algo por hacer, el
    // paso de documentos; con todo enviado, la revisión.
    final pasoActual = cuenta.aprobacion != EstadoAprobacion.pendiente
        ? null
        : faltan
        ? 1
        : 2;
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    return TarjetaPaginaCampo(
      key: const Key('cuenta-estado'),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChipEstadoMarketplace(etiqueta: pastilla, tono: tono, icono: icono),
            const SizedBox(height: EspaciadoCampo.m),
            TituloSeccionPaginaCampo(titulo: titulo, detalle: detalle),
            if (pasoActual != null) ...[
              const SizedBox(height: EspaciadoCampo.l),
              IndicadorPasosCampo(
                key: const Key('cuenta-pasos'),
                pasos: [
                  l10n.cuentaPasoRegistro,
                  l10n.cuentaPasoDocumentos,
                  l10n.cuentaPasoRevision,
                ],
                actual: pasoActual,
                soloBarras: ampliado,
              ),
              if (ampliado) ...[
                const SizedBox(height: EspaciadoCampo.s),
                ExcludeSemantics(
                  child: Text(
                    l10n.componentesPasoDe(
                      pasoActual + 1,
                      3,
                      pasoActual == 1
                          ? l10n.cuentaPasoDocumentos
                          : l10n.cuentaPasoRevision,
                    ),
                    style: EscalaPaginaCampo.secundario(context),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// El nombre de un requisito del servidor. Un código que la app no conoce se
/// muestra tal cual, legible: el servidor manda.
String etiquetaRequisitoCuenta(AppLocalizations l10n, String requisito) =>
    switch (requisito) {
      'selfie' => l10n.documentosTipoSelfie,
      'cedula_anverso' => l10n.documentosTipoCedulaAnverso,
      'cedula_reverso' => l10n.documentosTipoCedulaReverso,
      'documento_identidad' => l10n.estadoCuentaDocumentoIdentidad,
      RequisitoCuenta.registrarDron ||
      RequisitoCuenta.esperarRevisionDron => l10n.cuentaFaltaDron,
      RequisitoCuenta.subirFotosDron => l10n.cuentaFaltanFotosDron,
      _ => _legible(requisito),
    };

/// Por qué la cuenta no puede ofertar hoy, según el código del servidor.
String textoNoApto(AppLocalizations l10n, String motivo) => switch (motivo) {
  MotivoNoApto.proveedorNoAprobado ||
  MotivoNoApto.operadorNoAprobado => l10n.cuentaNoAptoCuenta,
  MotivoNoApto.dronNoAprobado => l10n.cuentaNoAptoDron,
  MotivoNoApto.documentosIncompletos => l10n.cuentaNoAptoDocumentos,
  MotivoNoApto.sinDron => l10n.cuentaNoAptoSinDron,
  MotivoNoApto.sinEquipo => l10n.cuentaNoAptoSinEquipo,
  MotivoNoApto.fueraDeVigencia => l10n.cuentaNoAptoVigencia,
  _ => l10n.cuentaNoAptoOtro,
};

/// El motivo que escribió la oficina, para seguir la frase tras él.
String _sinPuntoFinal(String motivo) =>
    motivo.endsWith('.') ? motivo.substring(0, motivo.length - 1) : motivo;

/// «Fotos: 1 aprobada · 2 en revisión», según el estado de cada una.
String resumenFotosDron(AppLocalizations l10n, List<FotoDelDron> fotos) {
  int cuantas(EstadoFotoDron e) => fotos.where((f) => f.estado == e).length;
  final enRevision = cuantas(EstadoFotoDron.enRevision);
  final aprobadas = cuantas(EstadoFotoDron.aprobada);
  final rechazadas = cuantas(EstadoFotoDron.rechazada);
  return l10n.proveedorDronFotos(
    [
      if (enRevision > 0) l10n.proveedorDronFotosEnRevision(enRevision),
      if (aprobadas > 0) l10n.proveedorDronFotosAprobadas(aprobadas),
      if (rechazadas > 0) l10n.proveedorDronFotosRechazadas(rechazadas),
    ].join(' · '),
  );
}

String _legible(String codigo) {
  final texto = codigo.replaceAll('_', ' ').trim();
  return texto.isEmpty
      ? texto
      : '${texto[0].toUpperCase()}${texto.substring(1)}';
}

/// El ícono de la casilla de un requisito (nunca una foto del documento).
IconData iconoRequisitoCuenta(String requisito) => switch (requisito) {
  'selfie' => Icons.face_retouching_natural_outlined,
  'cedula_anverso' || 'documento_identidad' => Icons.badge_outlined,
  'cedula_reverso' => Icons.flip_outlined,
  RequisitoCuenta.registrarDron ||
  RequisitoCuenta.esperarRevisionDron => Icons.flight_rounded,
  RequisitoCuenta.subirFotosDron => Icons.add_a_photo_outlined,
  _ => Icons.description_outlined,
};
