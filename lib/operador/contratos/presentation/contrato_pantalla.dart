import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/ui/transiciones_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_expandible_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:agroya/operador/contratos/di/dependencias_contratos.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/acciones_contrato_cubit.dart';
import 'package:agroya/operador/contratos/presentation/contratos_pantalla.dart';

/// Un contrato adjudicado. Agrocom no acompaña el trabajo en el lote (lo
/// acuerdan en persona las partes): la pantalla muestra lo acordado, el
/// contacto del cliente y el chat, y deja pasar a «En trabajo», rescindir el
/// contrato y, al final, calificar al cliente. Rescindir y calificar son
/// llamadas en línea con confirmación del servidor.
class ContratoPantalla extends StatelessWidget {
  const ContratoPantalla({required this.contrato, super.key});

  final Contrato contrato;

  @override
  Widget build(BuildContext context) {
    final deps = context.read<DependenciasContratos>();
    final l10n = AppLocalizations.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              AccionesContratoCubit(deps.acciones, contrato.id, l10n),
        ),
        BlocProvider(
          create: (context) => DisponibilidadCubit(
            context.read<CuentaProveedorRepositorio>(),
            null,
            l10n,
          )..cargar(),
        ),
      ],
      child: ContratoVista(contrato: contrato),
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
    final lista = ListView(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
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
    final principal = _accionPrincipal(
      context,
      cerrado: cerrado,
      puedeCalificar: puedeCalificar,
      disponibilidad: disponibilidad,
      contrato: contrato,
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

Future<void> _rescindir(BuildContext context) async {
  final cubit = context.read<AccionesContratoCubit>()..reiniciarRescision();
  await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const _DialogoRescindir()),
  );
}

Future<void> _calificar(BuildContext context) async {
  final cubit = context.read<AccionesContratoCubit>()..reiniciarCalificacion();
  await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const _HojaCalificar()),
  );
}

/// «Rescindir contrato»: el motivo es obligatorio (10 a 500 caracteres) y el
/// aviso dice qué cuesta. Es una llamada en línea: mientras espera, bloquea
/// los botones; si falla, lo dice aquí mismo y deja reintentar.
class _DialogoRescindir extends StatefulWidget {
  const _DialogoRescindir();

  @override
  State<_DialogoRescindir> createState() => _DialogoRescindirState();
}

class _DialogoRescindirState extends State<_DialogoRescindir> {
  final _clave = GlobalKey<FormState>();
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  String? _validar(String? texto) {
    final largo = (texto ?? '').trim().length;
    if (largo < largoMinimoMotivoRescision) {
      return AppLocalizations.of(
        context,
      ).contratoMotivoCorto(largoMinimoMotivoRescision);
    }
    return null;
  }

  void _confirmar() {
    if (!(_clave.currentState?.validate() ?? false)) return;
    context.read<AccionesContratoCubit>().rescindir(_motivo.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    // El par tonal del error: fondo y texto con contraste medido.
    final (:fondo, texto: sobreFondo) = paleta.contenedorDe(paleta.error);
    return BlocConsumer<AccionesContratoCubit, AccionesContratoEstado>(
      listenWhen: (a, b) => !a.rescindido && b.rescindido,
      listener: (context, estado) => Navigator.of(context).pop(true),
      builder: (context, estado) {
        final accion = estado.rescision;
        return AlertDialog(
          title: Text(l10n.contratoRescindirTitulo),
          content: SingleChildScrollView(
            child: Form(
              key: _clave,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AvisoMarketplace(
                    key: const ValueKey('aviso-rescindir'),
                    mensaje: l10n.contratoRescindirAviso,
                    tono: TonoAviso.alerta,
                  ),
                  const SizedBox(height: EspaciadoCampo.m),
                  TextFormField(
                    key: const ValueKey('motivo-rescision'),
                    controller: _motivo,
                    enabled: !accion.enviando,
                    autofocus: true,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: largoMaximoMotivoRescision,
                    textCapitalization: TextCapitalization.sentences,
                    validator: _validar,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: InputDecoration(
                      labelText: l10n.contratoMotivo,
                      helperText: l10n.contratoMotivoAyuda(
                        largoMinimoMotivoRescision,
                        largoMaximoMotivoRescision,
                      ),
                      helperMaxLines: 2,
                    ),
                  ),
                  if (accion.fallo) ...[
                    const SizedBox(height: EspaciadoCampo.m),
                    Semantics(
                      liveRegion: true,
                      child: AvisoMarketplace(
                        key: const ValueKey('error-rescision'),
                        mensaje: accion.mensaje!,
                        tono: TonoAviso.error,
                        icono: accion.sinRed ? Icons.wifi_off_rounded : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              key: const ValueKey('volver-rescision'),
              onPressed: accion.enviando
                  ? null
                  : () => Navigator.of(context).pop(false),
              child: Text(l10n.contratoVolver),
            ),
            FilledButton(
              key: const ValueKey('confirmar-rescision'),
              style: FilledButton.styleFrom(
                backgroundColor: fondo,
                foregroundColor: sobreFondo,
                minimumSize: const Size(64, ObjetivoTactilCampo.guantes),
              ),
              onPressed: accion.enviando ? null : _confirmar,
              child: accion.enviando
                  ? Semantics(
                      label: l10n.contratoRescindir,
                      liveRegion: true,
                      child: const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    )
                  : Text(l10n.contratoRescindir),
            ),
          ],
        );
      },
    );
  }
}

/// «Calificar al cliente»: estrellas, etiquetas y comentario opcionales. Es
/// una llamada en línea con sus estados de envío, error y sin red.
class _HojaCalificar extends StatefulWidget {
  const _HojaCalificar();

  @override
  State<_HojaCalificar> createState() => _HojaCalificarState();
}

class _HojaCalificarState extends State<_HojaCalificar> {
  final _comentario = TextEditingController();
  final _etiquetas = <EtiquetaCliente>{};
  int _estrellas = 0;

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  void _enviar() {
    if (_estrellas == 0) return;
    context.read<AccionesContratoCubit>().calificar(
      estrellas: _estrellas,
      etiquetas: Set.of(_etiquetas),
      comentario: _comentario.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final palabras = [
      l10n.calificarTocaEstrella,
      l10n.calificarMalo,
      l10n.calificarRegular,
      l10n.calificarBueno,
      l10n.calificarMuyBueno,
      l10n.calificarExcelente,
    ];
    return BlocConsumer<AccionesContratoCubit, AccionesContratoEstado>(
      listenWhen: (a, b) => !a.calificado && b.calificado,
      listener: (context, estado) {
        HapticaCampo.confirmacion();
        Navigator.of(context).pop(true);
      },
      builder: (context, estado) {
        final accion = estado.calificacion;
        final enviando = accion.enviando;
        return SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              EspaciadoCampo.l,
              0,
              EspaciadoCampo.l,
              EspaciadoCampo.l + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.contratoCalificarTitulo,
                    style: EscalaPaginaCampo.tituloEstado(context),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.l),
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: CalificacionCampo(
                      valor: _estrellas,
                      tamano: 44,
                      onCambio: enviando
                          ? null
                          : (v) => setState(() => _estrellas = v),
                    ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                Text(
                  palabras[_estrellas],
                  style: TipografiaCampo.tituloSeccion.copyWith(
                    color: _estrellas == 0
                        ? paleta.textoSecundario
                        : paleta.texto,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: EspaciadoCampo.l),
                Text(
                  l10n.contratoCalificarEtiquetas,
                  style: EscalaPaginaCampo.rotuloGrupo(context),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                Wrap(
                  spacing: EspaciadoCampo.s,
                  children: [
                    for (final e in EtiquetaCliente.values)
                      FilterChip(
                        key: ValueKey('etiqueta-cliente-${e.name}'),
                        label: Text(e.etiqueta),
                        selected: _etiquetas.contains(e),
                        onSelected: enviando
                            ? null
                            : (marcada) => setState(() {
                                marcada
                                    ? _etiquetas.add(e)
                                    : _etiquetas.remove(e);
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: EspaciadoCampo.m),
                TextField(
                  key: const ValueKey('comentario-cliente'),
                  controller: _comentario,
                  enabled: !enviando,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.contratoCalificarComentario,
                  ),
                ),
                if (accion.fallo) ...[
                  const SizedBox(height: EspaciadoCampo.s),
                  Semantics(
                    liveRegion: true,
                    child: AvisoMarketplace(
                      key: const ValueKey('error-calificacion'),
                      mensaje: accion.mensaje!,
                      tono: TonoAviso.error,
                      icono: accion.sinRed ? Icons.wifi_off_rounded : null,
                    ),
                  ),
                ],
                const SizedBox(height: EspaciadoCampo.l),
                BotonPrimarioCampo(
                  key: const ValueKey('enviar-calificacion-cliente'),
                  texto: accion.fallo
                      ? l10n.contratoCalificarReintentar
                      : l10n.contratoCalificarEnviar,
                  enviando: enviando,
                  textoEnviando: l10n.envioCalificando,
                  anchoCompleto: true,
                  onPressed: _estrellas == 0 ? null : _enviar,
                ),
              ],
            ),
          ),
        );
      },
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
