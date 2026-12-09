import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';
import 'package:agroya/nucleo/trabajo/presentation/hoja_rescision.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/ui/transiciones_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:agroya/nucleo/reclamos/presentation/reclamo_pantalla.dart';
import 'package:agroya/operador/calificar_cliente/presentation/calificar_cliente_pantalla.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/acciones_contrato_cubit.dart';
import 'package:agroya/operador/contratos/presentation/contratos_pantalla.dart';

/// Un contrato adjudicado. Agrocom no acompaña el trabajo en el lote (lo
/// acuerdan en persona las partes): la pantalla muestra lo acordado, el
/// contacto del cliente y el chat, y deja pasar a «En trabajo», rescindir el
/// contrato y, al final, calificar al cliente. Rescindir y calificar son
/// llamadas en línea con confirmación del servidor.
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

  /// El cliente pudo marcar «Trabajo terminado» o rescindir: se vuelve a leer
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
    return SuscripcionASolicitud(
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
        child: ContratoVista(contrato: _contrato),
      ),
    );
  }
}

/// Cabecera verde con pasto y el lote; el estado del contrato, el mapa
/// compacto que se abre a pantalla completa, lo acordado, el cliente con su
/// chat y las acciones: una principal anclada al pie («Pasar a En trabajo» o,
/// al terminar, «Calificar al cliente») y «Rescindir contrato» como acción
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
      disponibilidad: disponibilidad,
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
        Text(
          hectareasYCultivo(s),
          key: const ValueKey('servicio-hectareas-cultivo'),
          style: TipografiaCampo.cifraDato.copyWith(color: paleta.texto),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ChipEstadoMarketplace(
            etiqueta: etiqueta,
            tono: tono,
            icono: icono,
          ),
        ),
        if (rescindido) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              mensaje: l10n.contratoRescindidoAviso,
              icono: Icons.check_circle_rounded,
            ),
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
        if (s.terreno != null) ...[
          const SizedBox(height: EspaciadoCampo.l),
          MapaExpandibleCampo(
            lotes: [s.terreno!],
            seleccionado: s.terreno,
            altoMiniatura: _altoMapa,
            radio: RadioCampo.cuadro,
          ),
        ],
        const SizedBox(height: EspaciadoCampo.l),
        _Contacto(servicio: s, conChat: !cerrado),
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
          ],
          const SizedBox(height: EspaciadoCampo.m),
          // Acción destructiva y secundaria: en texto, nunca en el pie.
          TextButton.icon(
            key: const ValueKey('rescindir-contrato'),
            onPressed: () => _rescindir(context),
            icon: const Icon(Icons.gavel_rounded),
            label: Text(l10n.contratoRescindir),
            style: TextButton.styleFrom(
              foregroundColor: paleta.error,
              minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
              textStyle: TipografiaCampo.etiquetaCampo,
            ),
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

/// La única acción principal, anclada al pie: «Calificar al cliente» cuando
/// el contrato terminó o se rescindió y el servidor lo permite; «Pasar a En trabajo» mientras está en
/// ejecución y la disponibilidad no sea ya esa.
Widget? _accionPrincipal(
  BuildContext context, {
  required bool cerrado,
  required bool puedeCalificar,
  required DisponibilidadEstado disponibilidad,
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
  final propia = disponibilidad.propia;
  if (propia == null || propia.valor == Disponibilidad.enTrabajo) return null;
  return BotonPrimarioCampo(
    key: const ValueKey('pasar-en-trabajo'),
    texto: l10n.contratoPasarEnTrabajo,
    icono: Icons.work_rounded,
    enviando: disponibilidad.cambiando,
    anchoCompleto: true,
    onPressed: () =>
        context.read<DisponibilidadCubit>().cambiar(Disponibilidad.enTrabajo),
  );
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

/// La persona de contacto del cliente (solo tras la adjudicación: el
/// servidor no la entrega antes) y el chat, mientras el contrato siga vivo.
class _Contacto extends StatelessWidget {
  const _Contacto({required this.servicio, required this.conChat});

  final Contrato servicio;
  final bool conChat;

  @override
  Widget build(BuildContext context) {
    final s = servicio;
    if (s.contactoNombre == null && !conChat) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final puesto = [?s.contactoCargo, ?s.contactoEmpresa].join(' · ');
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              s.contactoNombre == null
                  ? l10n.trabajoClienteTitulo
                  : l10n.contactoOperadorTitulo,
              style: EscalaPaginaCampo.rotuloGrupo(context),
            ),
          ),
          if (s.contactoNombre != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              s.contactoNombre!,
              style: EscalaPaginaCampo.tituloSeccion(context),
            ),
            if (puesto.isNotEmpty)
              Text(
                puesto,
                key: const Key('contacto-cargo-empresa'),
                style: EscalaPaginaCampo.secundario(context),
              ),
            if (s.contactoTelefono != null) ...[
              const SizedBox(height: EspaciadoCampo.xs),
              Text(
                s.contactoTelefono!,
                style: TipografiaCampo.cifraDato.copyWith(color: paleta.texto),
              ),
            ],
          ],
          if (conChat) ...[
            const SizedBox(height: EspaciadoCampo.m),
            BotonSecundarioCampo(
              key: const ValueKey('servicio-chat'),
              texto: l10n.trabajoEscribirAlCliente,
              icono: Icons.chat_bubble_outline_rounded,
              enAcento: true,
              anchoCompleto: true,
              onPressed: () => Navigator.of(context).push(
                TransicionesCampo.detalle<void>(
                  (_) => ChatPantalla(
                    solicitudId: s.id,
                    subtitulo: s.terreno?.nombre,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lo acordado (precio, monto y periodo) y lo que hay que saber del terreno, en filas «rótulo / dato».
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
      if (s.precioHaAcordado != null)
        (
          l10n.proveedorEjecucionPrecioAcordado,
          l10n.proveedorEjecucionPor(
            FormatoMarketplace.bs(s.precioHaAcordado!),
          ),
          true,
        ),
      if (s.montoAcordado != null)
        (
          l10n.contratoMontoAcordado,
          FormatoMarketplace.bs(s.montoAcordado!),
          true,
        ),
      if (s.ventanaDesde != null && s.ventanaHasta != null)
        (
          l10n.contratoPeriodo,
          l10n.proveedorEjecucionAl(
            FormatoMarketplace.fechaCorta(s.ventanaDesde!),
            FormatoMarketplace.fechaCorta(s.ventanaHasta!),
          ),
          true,
        ),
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
      (
        l10n.proveedorEjecucionEstadoDelTerreno,
        s.accesoDificil
            ? l10n.proveedorEjecucionAccesoDificil
            : l10n.proveedorEjecucionAccesoNormal,
        false,
      ),
      if (s.referenciasAcceso != null)
        (l10n.proveedorEjecucionComoLlegar, s.referenciasAcceso!, false),
      if (s.colindantesSensibles != null)
        (l10n.proveedorEjecucionCuidar, s.colindantesSensibles!, false),
      if (s.observaciones != null)
        (l10n.proveedorEjecucionObservaciones, s.observaciones!, false),
    ];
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
                        ? TipografiaCampo.cifraDato.copyWith(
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
