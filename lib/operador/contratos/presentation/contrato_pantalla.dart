import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';
import 'package:agroya/nucleo/trabajo/presentation/seccion_avances.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/trabajo/presentation/hoja_rescision.dart';
import 'package:agroya/nucleo/trabajo/presentation/secciones_trabajo.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/ui/transiciones_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agroya/nucleo/marketplace/solicitudes/presentation/disposicion_lotes.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/negociacion/presentation/observaciones_cliente.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:agroya/nucleo/reclamos/presentation/reclamo_pantalla.dart';
import 'package:agroya/operador/calificar_cliente/presentation/calificar_cliente_pantalla.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/nucleo/notificaciones/presentation/marca_pantalla_abierta.dart';
import 'package:agroya/operador/contratos/presentation/acciones_contrato_cubit.dart';
import 'package:agroya/operador/contratos/presentation/contratos_pantalla.dart';

/// Un contrato adjudicado. Agrocom no acompaña el trabajo en el lote (lo
/// acuerdan en persona las partes): la pantalla muestra lo acordado, el
/// contacto del cliente y el chat, y deja marcar «Trabajo terminado» (solo el
/// operador lo hace, ADR 0061), pasar a «En trabajo», rescindir y, al final,
/// calificar al cliente. Terminar, rescindir y calificar son llamadas en línea con confirmación del servidor.
class ContratoPantalla extends StatefulWidget {
  const ContratoPantalla({
    required this.contrato,
    this.calificacionOfrecida = false,
    super.key,
  });

  final Contrato contrato;

  /// La calificación ya se ofreció y la persona eligió ver el trabajo: no
  /// vuelve a abrirse sola.
  final bool calificacionOfrecida;

  @override
  State<ContratoPantalla> createState() => _ContratoPantallaState();
}

class _ContratoPantallaState extends State<ContratoPantalla> {
  late Contrato _contrato = widget.contrato;
  late final AccionesContratoCubit _acciones = AccionesContratoCubit(
    widget.contrato.id,
  );

  /// La calificación se ofrece sola una vez por sesión de pantalla.
  late bool _calificacionOfrecida = widget.calificacionOfrecida;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ofrecerCalificar());
  }

  @override
  void dispose() {
    unawaited(_acciones.close());
    super.dispose();
  }

  /// Si el trabajo ya terminó y el servidor deja calificar al cliente, abre
  /// la calificación (una sola vez, solo si esta es la ruta visible: no
  /// encima de un diálogo ni de otra pantalla). La calificación reemplaza al
  /// trabajo (no se apilan); «atrás» vuelve a la lista.
  void _ofrecerCalificar() {
    if (!mounted || _calificacionOfrecida) return;
    if (_contrato.estado != EstadoContrato.finalizado ||
        !_contrato.puedeCalificarCliente) {
      return;
    }
    if (ModalRoute.of(context)?.isCurrent != true) return;
    _calificacionOfrecida = true;
    final trabajo = _contrato;
    unawaited(
      Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (contextoPagina) => CalificarClientePantalla(
            solicitudId: _acciones.solicitudId,
            // La salida al trabajo (monto y reclamo) sin calificar todavía.
            alVerTrabajo: () => Navigator.of(contextoPagina).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => ContratoPantalla(
                  contrato: trabajo,
                  calificacionOfrecida: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// «Trabajo terminado» quedó registrado: se muestra ya y se vuelve a leer
  /// para saber si se puede calificar.
  void _alTerminar() {
    setState(
      () => _contrato = _contrato.copiarCon(estado: EstadoContrato.finalizado),
    );
    unawaited(_recargar());
  }

  /// El trabajo pudo terminar o rescindirse en otro lado: se vuelve a leer
  /// el trabajo para habilitar «Calificar al cliente». Si falla, se queda
  /// lo que se ve.
  Future<void> _recargar() async {
    final repositorio = context.read<ContratosRepositorio?>();
    if (repositorio == null) return;
    try {
      final nuevo = await repositorio.trabajoPorSolicitud(_contrato.id);
      if (nuevo != null && mounted) {
        setState(() => _contrato = nuevo);
        _ofrecerCalificar();
      }
    } on FallaMarketplace {
      // Se conserva la última lectura.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MarcaPantallaAbierta(
      solicitudId: _contrato.id,
      pantalla: PantallaDeSolicitud.trabajo,
      child: SuscripcionASolicitud(
        solicitudId: _contrato.id,
        alRecargar: (_) => _recargar(),
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: _acciones),
            BlocProvider(
              create: (context) => DisponibilidadCubit(
                context.read<CuentaProveedorRepositorio>(),
                null,
                l10n,
              )..cargar(),
            ),
          ],
          child: BlocListener<AccionesContratoCubit, AccionesContratoEstado>(
            listenWhen: (a, b) =>
                a.terminado != b.terminado || a.fallo != b.fallo,
            listener: (context, estado) {
              if (estado.terminado) return _alTerminar();
              // Ya no está en marcha: se lee cómo quedó.
              if (estado.fallo == FalloTerminar.noPermitido) {
                unawaited(_recargar());
              }
            },
            child: ContratoVista(contrato: _contrato),
          ),
        ),
      ),
    );
  }
}

/// Cabecera verde con pasto y el lote; el estado del contrato, el mapa
/// compacto que se abre a pantalla completa, lo acordado, el cliente con su
/// chat y las acciones: una principal anclada al pie («Trabajo terminado» y,
/// después, «Calificar al cliente»), «Pasar a En trabajo» como secundaria y «Rescindir contrato» como acción
/// secundaria y destructiva.
class ContratoVista extends StatelessWidget {
  const ContratoVista({required this.contrato, super.key});

  final Contrato contrato;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabeceraVerdeCampo(
            titulo: contrato.terreno?.nombre ?? l10n.proveedorEjecucionServicio,
            alVolver: () => Navigator.of(context).maybePop(),
            ladoVolver: ObjetivoTactilCampo.guantes,
            conPasto: true,
          ),
          Expanded(child: _Contenido(servicio: contrato)),
        ],
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.servicio});

  final Contrato servicio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = servicio;
    final paleta = context.paleta;
    final contrato = context.watch<AccionesContratoCubit>().state;
    final disponibilidad = context.watch<DisponibilidadCubit>().state;
    final rescindido = contrato.rescindido;
    final cerrado = rescindido || !s.estado.activo;
    final puedeCalificar = rescindido || s.puedeCalificarCliente;
    final (tono, icono) = rescindido
        ? (TonoEstado.error, Icons.block_rounded)
        : estiloEstado(s.estado);
    final etiqueta = rescindido
        ? l10n.contratoRescindidoEstado
        : s.estado.etiqueta;
    final principal = _accionPrincipal(
      context,
      cerrado: cerrado,
      puedeCalificar: puedeCalificar,
      enMarcha: s.estado == EstadoContrato.enCurso,
      contrato: contrato,
    );
    final lista = ListView(
      // Sin acción anclada, el último elemento no queda bajo la barra del
      // sistema; con ella, el área segura ya la cubre el pie.
      padding: EdgeInsets.fromLTRB(
        EspaciadoCampo.l,
        EspaciadoCampo.l,
        EspaciadoCampo.l,
        EspaciadoCampo.l + (principal == null ? context.insetInferior : 0),
      ),
      children: [
        EstadoTrabajo(etiqueta: etiqueta, tono: tono, icono: icono),
        if (rescindido || s.rescindidaPor != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoRescisionTrabajo(
            mensaje: _mensajeRescision(l10n, s, rescindido),
          ),
        ],
        if (contrato.calificado) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              mensaje: l10n.contratoCalificarGracias,
              icono: Icons.check_circle_rounded,
            ),
          ),
        ],
        const SizedBox(height: EspaciadoCampo.l),
        // Terminado, el chat queda como historial de solo lectura.
        _Contacto(
          servicio: s,
          conChat: s.estado != EstadoContrato.rescindido && !rescindido,
          historial: cerrado,
        ),
        const SizedBox(height: EspaciadoCampo.l),
        TarjetaAcordadoTrabajo(
          hectareas: s.hectareas,
          precioHa: s.precioHaAcordado,
          monto: s.montoAcordado,
          periodoDesde: s.ventanaDesde,
          periodoHasta: s.ventanaHasta,
        ),
        SeccionAvances(
          key: const ValueKey('avances'),
          solicitudId: s.id,
          parte: ParteTrabajo.proveedor,
          enMarcha: !cerrado,
        ),
        const SizedBox(height: EspaciadoCampo.l),
        Text(
          hectareasYCultivo(s),
          key: const ValueKey('servicio-hectareas-cultivo'),
          style: TipografiaCampo.metadatoFuerte.copyWith(color: paleta.texto),
        ),
        if (s.terreno != null && s.terreno!.poligono.isNotEmpty) ...[
          const SizedBox(height: EspaciadoCampo.s),
          MapaExpandibleCampo(
            lotes: [s.terreno!],
            seleccionado: s.terreno,
            altoMiniatura: _altoMapa,
            radio: RadioCampo.cuadro,
          ),
        ],
        if (s.detalleHectareas case final texto?) ...[
          const SizedBox(height: EspaciadoCampo.l),
          DetalleHectareas(texto),
        ],
        if (s.observaciones case final texto?) ...[
          const SizedBox(height: EspaciadoCampo.l),
          ObservacionesCliente(texto),
        ],
        const SizedBox(height: EspaciadoCampo.l),
        _Datos(servicio: s),
        if (!rescindido &&
            (s.estado == EstadoContrato.finalizado ||
                s.estado == EstadoContrato.enReclamo)) ...[
          const SizedBox(height: EspaciadoCampo.m),
          _EntradaReclamo(servicio: s),
        ],
        if (!cerrado) ...[
          const SizedBox(height: EspaciadoCampo.l),
          Text(
            l10n.contratoAcuerdoEnPersona,
            style: EscalaPaginaCampo.secundario(context),
          ),
          if (disponibilidad.error || disponibilidad.aviso != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Semantics(
              liveRegion: true,
              child: AvisoMarketplace(
                key: const ValueKey('aviso-disponibilidad'),
                mensaje: disponibilidad.aviso ?? l10n.contratoSinRed,
                tono: TonoAviso.error,
                icono: disponibilidad.sinRed ? Icons.wifi_off_rounded : null,
              ),
            ),
            if (disponibilidad.error) ...[
              const SizedBox(height: EspaciadoCampo.s),
              BotonSecundarioCampo(
                key: const ValueKey('reintentar-disponibilidad'),
                texto: l10n.contratoCalificarReintentar,
                icono: Icons.refresh_rounded,
                anchoCompleto: true,
                onPressed: context.read<DisponibilidadCubit>().cargar,
              ),
            ],
          ] else if (disponibilidad.propia?.valor ==
              Disponibilidad.enTrabajo) ...[
            const SizedBox(height: EspaciadoCampo.m),
            AvisoMarketplace(
              key: const ValueKey('aviso-en-trabajo'),
              mensaje: l10n.contratoYaEnTrabajo,
              icono: Icons.work_outline_rounded,
            ),
          ] else if (disponibilidad.propia != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            BotonSecundarioCampo(
              key: const ValueKey('pasar-en-trabajo'),
              texto: l10n.contratoPasarEnTrabajo,
              icono: Icons.work_rounded,
              enAcento: true,
              enviando: disponibilidad.cambiando,
              anchoCompleto: true,
              onPressed: () => context.read<DisponibilidadCubit>().cambiar(
                Disponibilidad.enTrabajo,
              ),
            ),
          ],
          if (_mensajeFallo(l10n, contrato.fallo) case final fallo?) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Semantics(
              liveRegion: true,
              child: AvisoMarketplace(
                key: const ValueKey('aviso-terminar'),
                mensaje: fallo,
                tono: TonoAviso.error,
                icono: contrato.fallo == FalloTerminar.sinConexion
                    ? Icons.wifi_off_rounded
                    : null,
              ),
            ),
          ],
          const SizedBox(height: EspaciadoCampo.m),
          // Acción destructiva y secundaria: en texto, nunca en el pie.
          AccionRescindirTrabajo(
            alto: ObjetivoTactilCampo.guantes,
            onPressed: contrato.terminando ? null : () => _rescindir(context),
          ),
        ],
      ],
    );
    if (principal == null) return lista;
    return Column(
      children: [
        Expanded(child: lista),
        DecoratedBox(
          decoration: BoxDecoration(
            color: paleta.fondo,
            border: Border(top: BorderSide(color: paleta.borde)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(EspaciadoCampo.l),
              child: principal,
            ),
          ),
        ),
      ],
    );
  }

  /// Alto del mapa compacto.
  static const double _altoMapa = 160;
}

/// Quién rescindió, o el aviso de que se rescindió desde esta pantalla. El
/// motivo del cliente no se muestra al operador (decisión del dueño, #480);
/// el propio, sí.
String _mensajeRescision(AppLocalizations l10n, Contrato s, bool desdeAqui) {
  if (s.rescindidaPor == 'cliente') return l10n.trabajoRescindidoPorCliente;
  if (s.rescindidaPor != null) {
    return l10n.seguimientoRescindidoPorTi(s.motivoRescision ?? '');
  }
  return l10n.contratoRescindidoAviso;
}

String? _mensajeFallo(AppLocalizations l10n, FalloTerminar? fallo) =>
    switch (fallo) {
      FalloTerminar.sinConexion => l10n.seguimientoAccionSinConexion,
      FalloTerminar.noPermitido => l10n.seguimientoAccionNoPermitida,
      FalloTerminar.rechazado => l10n.seguimientoAccionFallo,
      null => null,
    };

/// La única acción principal, anclada al pie: «Trabajo terminado» mientras
/// está en marcha; «Calificar al cliente» cuando terminó o se rescindió y el
/// servidor lo permite.
Widget? _accionPrincipal(
  BuildContext context, {
  required bool cerrado,
  required bool puedeCalificar,
  required bool enMarcha,
  required AccionesContratoEstado contrato,
}) {
  final l10n = AppLocalizations.of(context);
  if (cerrado) {
    if (contrato.calificado || !puedeCalificar) return null;
    return BotonPrimarioCampo(
      key: const ValueKey('calificar-cliente'),
      texto: l10n.contratoCalificarCliente,
      icono: Icons.star_rounded,
      anchoCompleto: true,
      onPressed: () => _calificar(context),
    );
  }
  if (!enMarcha) return null;
  return BotonPrimarioCampo(
    key: const ValueKey('trabajo-terminado'),
    texto: l10n.trabajoTerminarAccion,
    icono: Icons.task_alt_rounded,
    enviando: contrato.terminando,
    textoEnviando: l10n.envioConfirmando,
    anchoCompleto: true,
    onPressed: () => _terminar(context),
  );
}

/// Confirma y marca «Trabajo terminado»: se cierra el chat y se abre la
/// calificación, y no se deshace.
Future<void> _terminar(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final cubit = context.read<AccionesContratoCubit>();
  final repositorio = context.read<ContratosRepositorio>();
  final si = await showDialog<bool>(
    context: context,
    builder: (dialogo) => AlertDialog(
      title: Text(l10n.trabajoTerminarTitulo),
      content: Text(l10n.trabajoTerminarCuerpo),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogo).pop(false),
          child: Text(l10n.trabajoVolver),
        ),
        FilledButton(
          key: const ValueKey('confirmar-terminado'),
          onPressed: () => Navigator.of(dialogo).pop(true),
          child: Text(l10n.trabajoTerminarSi),
        ),
      ],
    ),
  );
  if (si ?? false) await cubit.terminar(repositorio);
}

/// «Rescindir trabajo»: la hoja pide al servidor la consecuencia y la muestra
/// antes de confirmar; si se rescindió, el contrato lo refleja.
Future<void> _rescindir(BuildContext context) async {
  final cubit = context.read<AccionesContratoCubit>();
  final hecha = await mostrarRescision(context, solicitudId: cubit.solicitudId);
  if (hecha) cubit.rescisionConfirmada();
}

Future<void> _calificar(BuildContext context) async {
  final cubit = context.read<AccionesContratoCubit>();
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => CalificarClientePantalla(
        solicitudId: cubit.solicitudId,
        alCalificar: cubit.calificacionRegistrada,
      ),
    ),
  );
}

/// «Hacer un reclamo» (o «Ver mi reclamo» si el trabajo está en reclamo):
/// abre el reclamo del trabajo. El plazo y los motivos válidos los decide el
/// servidor; esto no es un ticket de soporte.
class _EntradaReclamo extends StatelessWidget {
  const _EntradaReclamo({required this.servicio});

  final Contrato servicio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final enReclamo = servicio.estado == EstadoContrato.enReclamo;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: const ValueKey('reclamo-entrada'),
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => ReclamoPantalla(
              solicitudId: servicio.id,
              lado: LadoReclamo.proveedor,
            ),
          ),
        ),
        icon: const Icon(Icons.flag_outlined),
        label: Text(
          enReclamo ? l10n.reclamoEntradaVer : l10n.reclamoEntradaNuevo,
        ),
        style: TextButton.styleFrom(
          foregroundColor: paleta.acentoTexto,
          minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
          textStyle: TipografiaCampo.etiquetaCampo,
        ),
      ),
    );
  }
}

/// El cliente (solo tras la adjudicación: el servidor no entrega sus datos
/// antes) y el chat; con [historial] (el trabajo terminó) solo se lee.
class _Contacto extends StatelessWidget {
  const _Contacto({
    required this.servicio,
    required this.conChat,
    required this.historial,
  });

  final Contrato servicio;
  final bool conChat;
  final bool historial;

  @override
  Widget build(BuildContext context) {
    final s = servicio;
    if (s.contactoNombre == null && !conChat) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return TarjetaOtraParteTrabajo(
      rotulo: l10n.trabajoClienteTitulo,
      nombre: s.contactoNombre,
      telefono: s.contactoTelefono,
      otrosNumeros: s.contactosDeReferencia,
      textoChat: historial
          ? l10n.trabajoVerMensajes
          : l10n.trabajoEscribirAlCliente,
      alChat: conChat
          ? () => Navigator.of(context).push(
              TransicionesCampo.detalle<void>(
                (_) => ChatConClientePantalla(
                  solicitudId: s.id,
                  subtitulo: s.terreno?.nombre,
                ),
              ),
            )
          : null,
    );
  }
}

/// Lo que hay que saber del terreno, en filas «rótulo / dato».
class _Datos extends StatelessWidget {
  const _Datos({required this.servicio});

  final Contrato servicio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = servicio;
    final paleta = context.paleta;
    // (rótulo, valor, ¿es cifra?): el precio y la fecha van en mono.
    final filas = <(String, String, bool)>[
      if (s.producto != null && s.producto!.isNotEmpty)
        (l10n.proveedorEjecucionProducto, s.producto!, false),
      if (s.aportaProducto != null)
        (
          l10n.proveedorEjecucionPoneProducto,
          s.aportaProducto == 'cliente'
              ? l10n.proveedorEjecucionCliente
              : l10n.proveedorEjecucionTu,
          false,
        ),
      if (etiquetaObstaculos(l10n, s.limpieza) case final obstaculos?)
        (l10n.detalleSolicitudObstaculos, obstaculos, false),
      if (etiquetaDisposicionLotes(l10n, s.disposicionLotes) case final lotes?)
        (l10n.detalleSolicitudLotes, lotes, false),
      if (s.referenciasAcceso != null)
        (l10n.proveedorEjecucionComoLlegar, s.referenciasAcceso!, false),
      if (s.colindantesSensibles != null)
        (l10n.proveedorEjecucionCuidar, s.colindantesSensibles!, false),
    ];
    if (filas.isEmpty) return const SizedBox.shrink();
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.trabajoDatosDelServicio,
              style: EscalaPaginaCampo.tituloSeccion(context),
            ),
          ),
          for (var i = 0; i < filas.length; i++) ...[
            if (i > 0)
              Divider(height: EspaciadoCampo.xl, color: paleta.borde)
            else
              const SizedBox(height: EspaciadoCampo.m),
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rótulo pequeño (12) sobre el valor (14/700, o la cifra
                  // en mono): la escala se lee sin que todo mida lo mismo.
                  Text(
                    filas[i].$1,
                    style: EscalaPaginaCampo.rotuloGrupo(context),
                  ),
                  const SizedBox(height: EspaciadoCampo.xs / 2),
                  Text(
                    filas[i].$2,
                    style: filas[i].$3
                        ? TipografiaCampo.metadatoFuerte.copyWith(
                            color: paleta.texto,
                          )
                        : EscalaPaginaCampo.tituloFila(context),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
