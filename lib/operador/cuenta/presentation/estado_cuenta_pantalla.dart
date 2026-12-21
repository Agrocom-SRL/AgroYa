import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/documento_detalle_pantalla.dart';
import 'package:agroya/operador/cuenta/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/textos_cuenta.dart';
import 'package:agroya/operador/dron/presentation/dron_formulario_pantalla.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';

/// Lleva al contenido (el mapa de solicitudes) cuando la persona ya terminó
/// sus pendientes, aunque la cuenta siga en revisión (ADR 0058,
/// [EstadoCuentaProveedor.puedeVerMapa]). Mientras le falte algo, muestra
/// [EstadoCuentaPantalla]. Ofertar lo frena el servidor, no esta puerta.
/// Relee el estado al volver de segundo plano y cuando el servidor avisa que
/// la cuenta cambió (`cuenta.actualizada` en el [BusDeCambios]).
class PuertaAprobacion extends StatelessWidget {
  const PuertaAprobacion({required this.child, this.siAprobada, super.key});

  final Widget child;

  /// Envuelve al [child] solo con la cuenta aprobada (el aviso de permisos
  /// de las alertas, ADR 0036: solo la aprobada recibe solicitudes nuevas).
  final Widget Function(Widget child)? siAprobada;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          EstadoCuentaCubit(context.read<CuentaProveedorRepositorio>())
            ..cargar(),
      child: _Observador(siAprobada: siAprobada, child: child),
    );
  }
}

class _Observador extends StatefulWidget {
  const _Observador({required this.child, this.siAprobada});

  final Widget child;
  final Widget Function(Widget child)? siAprobada;

  @override
  State<_Observador> createState() => _ObservadorState();
}

class _ObservadorState extends State<_Observador> with WidgetsBindingObserver {
  StreamSubscription<void>? _cambiosCuenta;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Aprobación, rechazo o documentos revisados: el servidor avisa por el
    // canal en vivo y la pantalla se relee sola, sin botón «Actualizar».
    final cubit = context.read<EstadoCuentaCubit>();
    _cambiosCuenta = context.read<BusDeCambios?>()?.cuentaActualizada.listen(
      (_) => cubit.actualizar(),
    );
  }

  @override
  void dispose() {
    unawaited(_cambiosCuenta?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) {
      context.read<EstadoCuentaCubit>().actualizar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<EstadoCuentaCubit, EstadoCuentaEstado>(
      builder: (context, estado) => switch (estado) {
        // Carga y error ya con la forma de la página: la cabecera verde y
        // la tarjeta del estado, sin un indicador suelto.
        EstadoCuentaCargando() => PaginaPerfilCampo(
          titulo: l10n.cuentaEstadoTitulo,
          conVolver: false,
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
        ),
        EstadoCuentaError(:final mensaje, :final sinRed) => PaginaPerfilCampo(
          titulo: l10n.cuentaEstadoTitulo,
          conVolver: false,
          cuerpo: EstadoErrorMarketplace(
            titulo: l10n.cuentaErrorCarga,
            detalle: sinRed
                ? l10n.cuentaSinRed
                : (mensaje ?? l10n.cuentaErrorDetalle),
            sinConexion: sinRed,
            onReintentar: context.read<EstadoCuentaCubit>().cargar,
          ),
        ),
        EstadoCuentaListo(:final cuenta) when cuenta.puedeVerMapa =>
          cuenta.aprobada && widget.siAprobada != null
              ? widget.siAprobada!(widget.child)
              : widget.child,
        EstadoCuentaListo() => const EstadoCuentaPantalla(),
      },
    );
  }
}

/// Estado de la cuenta del proveedor no aprobado («Termina tu registro»,
/// «En revisión», rechazada o suspendida) y qué falta, como página del
/// perfil sin volver ([PaginaPerfilCampo]): es la raíz de la pestaña Mapa
/// mientras el servidor no aprueba la cuenta.
///
/// - Tarjeta de estado: pastilla con ícono y texto (no solo color), título
///   y qué significa y, mientras la cuenta está pendiente, el paso a paso
///   (registro, documentos, revisión) con el paso en curso; el motivo, si lo
///   hay, en un aviso de alerta.
/// - «Qué falta»: una fila tocable por cada cosa que la persona todavía
///   tiene que hacer (cada documento sin enviar, el dron o sus fotos) que
///   lleva directo a donde se completa; un documento enviado (en revisión)
///   ya no aparece. Al volver se relee el estado; también al tirar hacia
///   abajo y cuando el servidor avisa un cambio de la cuenta. No hay botón «Actualizar» ni «Subir
///   documentos».
/// - Al pie, solo tras un rechazo, la acción principal «Volver a enviar a
///   revisión». Acciones de 56 (72 en el oscuro de campo).
class EstadoCuentaPantalla extends StatelessWidget {
  const EstadoCuentaPantalla({this.conVolver = false, super.key});

  /// Con flecha de volver: abierta encima de otra pantalla ([abrir]).
  final bool conVolver;

  /// Abre el Estado de cuenta encima de la pantalla actual (p. ej. al
  /// intentar ofertar con la cuenta en revisión).
  static Future<void> abrir(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider(
        create: (c) =>
            EstadoCuentaCubit(c.read<CuentaProveedorRepositorio>())..cargar(),
        child: const EstadoCuentaPantalla(conVolver: true),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final estado = context.watch<EstadoCuentaCubit>().state;
    if (estado is! EstadoCuentaListo) {
      return conVolver
          ? PaginaPerfilCampo(
              titulo: l10n.cuentaEstadoTitulo,
              cuerpo: const Center(child: CircularProgressIndicator()),
            )
          : const SizedBox.shrink();
    }
    final cuenta = estado.cuenta;
    final faltanDocumentos =
        cuenta.aprobacion == EstadoAprobacion.pendiente &&
        cuenta.siguientePaso == SiguientePasoProveedor.subirDocumentos;
    final (
      titulo,
      detalle,
      icono,
      tono,
      pastilla,
    ) = switch (cuenta.aprobacion) {
      EstadoAprobacion.pendiente when faltanDocumentos => (
        l10n.cuentaTerminaRegistroTitulo,
        l10n.cuentaTerminaRegistroDetalle,
        Icons.upload_file_rounded,
        TonoEstado.neutro,
        l10n.cuentaEstadoFaltanDocumentos,
      ),
      EstadoAprobacion.rechazado => (
        l10n.cuentaRechazadaTitulo,
        l10n.cuentaRechazadaDetalle,
        Icons.cancel_outlined,
        TonoEstado.error,
        l10n.perfilEstadoRechazado,
      ),
      EstadoAprobacion.suspendido => (
        l10n.cuentaSuspendidaTitulo,
        l10n.cuentaSuspendidaDetalle,
        Icons.pause_circle_outline_rounded,
        TonoEstado.alerta,
        l10n.perfilEstadoSuspendido,
      ),
      _ => (
        l10n.cuentaEnRevisionTitulo,
        l10n.cuentaEnRevisionDetalle,
        Icons.hourglass_top_rounded,
        TonoEstado.info,
        l10n.perfilEstadoEnRevision,
      ),
    };
    final cubit = context.read<EstadoCuentaCubit>();
    final lado = ladoTactilDocumentos(context);
    // El paso a paso solo mientras la cuenta espera: el servidor dice si
    // faltan documentos (paso 2) o si ya está en revisión (paso 3).
    final pasoActual = cuenta.aprobacion != EstadoAprobacion.pendiente
        ? null
        : cuenta.debeSubirDocumentos
        ? 1
        : 2;
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    final Widget? boton = cuenta.debeCorregir
        ? BotonPrimarioCampo(
            key: const Key('cuenta-reenviar'),
            texto: l10n.cuentaReenviar,
            anchoCompleto: true,
            enviando: estado.reenviando,
            textoEnviando: l10n.envioReenviando,
            onPressed: () => cubit.reenviar(mensajeSinRed: l10n.cuentaSinRed),
          )
        : null;
    final faltaDron =
        cuenta.siguientePaso == SiguientePasoProveedor.registrarDron;
    final faltanFotosDron =
        cuenta.siguientePaso == SiguientePasoProveedor.subirFotosDron;
    // Sin dron, directo al formulario; con el dron sin fotos, a «Mis
    // drones», donde se abre el dron para agregarlas. Al volver se relee.
    Future<void> abrir(Widget pantalla) async {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
      await cubit.actualizar();
    }

    final pie = boton == null
        ? null
        : ConstrainedBox(
            constraints: BoxConstraints(minHeight: lado),
            child: boton,
          );
    return PaginaPerfilCampo(
      titulo: l10n.cuentaEstadoTitulo,
      conVolver: conVolver,
      pie: pie,
      cuerpo: RefreshIndicator(
        onRefresh: cubit.actualizar,
        child: ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            TarjetaPaginaCampo(
              key: const Key('cuenta-estado'),
              child: Semantics(
                liveRegion: true,
                container: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ChipEstadoMarketplace(
                      etiqueta: pastilla,
                      tono: tono,
                      icono: icono,
                    ),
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
            ),
            if (cuenta.motivo != null &&
                cuenta.aprobacion != EstadoAprobacion.pendiente) ...[
              const SizedBox(height: EspaciadoCampo.m),
              AvisoMarketplace(
                mensaje: l10n.cuentaMotivo(cuenta.motivo!),
                tono: TonoAviso.alerta,
              ),
            ],
            if (estado.aviso != null) ...[
              const SizedBox(height: EspaciadoCampo.m),
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  mensaje: estado.aviso!,
                  tono: TonoAviso.error,
                ),
              ),
            ],
            const SizedBox(height: PaginaPerfilCampo.separacion),
            GrupoFilasCampo(
              key: const Key('cuenta-que-falta'),
              titulo: l10n.cuentaQueFalta,
              filas: [
                if (cuenta.pendientes.isEmpty && !faltaDron && !faltanFotosDron)
                  FilaAjusteCampo(
                    icono: Icons.task_alt_rounded,
                    titulo: l10n.cuentaNadaFalta,
                  ),
                for (final tipo in cuenta.pendientes)
                  FilaAjusteCampo(
                    clave: Key('cuenta-falta-${tipo.codigo}'),
                    accionRequerida: true,
                    icono: tipo.icono,
                    titulo: tipo.etiqueta(l10n),
                    detalle: l10n.cuentaFaltaDocumentoDetalle,
                    alToque: () => abrirDocumento(
                      context,
                      tipo,
                      alVolver: cubit.actualizar,
                    ),
                  ),
                if (faltaDron)
                  FilaAjusteCampo(
                    clave: const Key('cuenta-falta-dron'),
                    accionRequerida: true,
                    icono: Icons.flight_rounded,
                    titulo: l10n.cuentaFaltaDron,
                    detalle: l10n.cuentaFaltaDronDetalle,
                    alToque: () => abrir(const DronFormularioPantalla()),
                  ),
                if (faltanFotosDron)
                  FilaAjusteCampo(
                    clave: const Key('cuenta-falta-fotos-dron'),
                    accionRequerida: true,
                    icono: Icons.add_a_photo_outlined,
                    titulo: l10n.cuentaFaltanFotosDron,
                    detalle: l10n.cuentaFaltanFotosDronDetalle,
                    alToque: () => abrir(const DronesPantalla()),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
