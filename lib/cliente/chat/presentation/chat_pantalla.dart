import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/envivo/domain/puente_socket.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart'
    show OperacionRechazada;
import '../../../nucleo/marketplace/foto_preparador.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/notificaciones/presentation/marca_pantalla_abierta.dart';
import '../../../nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';
import '../../../nucleo/permisos/permiso_app.dart';
import '../../../nucleo/permisos/presentation/asegurar_permiso.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../comun/presentation/cabecera_pagina_cliente.dart';
import '../../comun/presentation/estado_falla.dart';
import '../../comun/presentation/foto_remota.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/domain/solicitudes_repositorio.dart';
import '../domain/chat.dart';
import '../domain/chat_repositorio.dart';
import 'chat_cubit.dart';

/// Chat de texto con el operador adjudicado. Los mensajes llegan por el bus de
/// cambios mientras la pantalla está abierta; el cliente escribe en línea y, si
/// el envío falla, el texto queda en el campo para reintentar.
class ChatPantalla extends StatefulWidget {
  const ChatPantalla({
    required this.solicitudId,
    this.titulo,
    this.textoInicial,
    super.key,
  });

  final String solicitudId;

  /// Título fijo de la cabecera. Antes de adjudicar es el alias del operador
  /// («Operador A»): su nombre no se muestra hasta que el cliente elige.
  final String? titulo;

  /// Texto ya escrito en el campo al abrir, editable: la oferta citada al
  /// preguntar por un precio. No se envía solo.
  final String? textoInicial;

  /// Cada cuánto se leen los mensajes nuevos; `null` lo apaga.

  @override
  State<ChatPantalla> createState() => _ChatPantallaState();
}

class _ChatPantallaState extends State<ChatPantalla> {
  /// El servicio, para la cabecera (operador y lote). Si no carga, la
  /// cabecera queda genérica: el chat funciona igual.
  Solicitud? _solicitud;

  @override
  void initState() {
    super.initState();
    _cargarSolicitud();
  }

  late final Future<Solicitud?> _futura = _traerSolicitud();

  Future<Solicitud?> _traerSolicitud() async {
    try {
      return await context.read<SolicitudesRepositorio>().porId(
        widget.solicitudId,
      );
    } on Object {
      return null;
    }
  }

  Future<void> _cargarSolicitud() async {
    final s = await _futura;
    if (mounted && s != null) setState(() => _solicitud = s);
  }

  /// El proveedor adjudicado, para suscribirse a su conversación.
  Future<int?> _proveedorAdjudicado() async =>
      int.tryParse((await _futura)?.proveedorId ?? '');

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          ChatCubit(
              repositorio: context.read<ChatRepositorio>(),
              solicitudId: widget.solicitudId,
              puente: context.read<PuenteSocket?>(),
              proveedorId: _proveedorAdjudicado,
            )
            ..cargar()
            ..seguirEnVivo(),
      child: _MarcaChat(
        solicitudId: widget.solicitudId,
        child: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Cabecera(solicitud: _solicitud, titulo: widget.titulo),
              Expanded(child: _Cuerpo(textoInicial: widget.textoInicial)),
            ],
          ),
        ),
      ),
    );
  }
}

/// La banda de pasto con el nombre del operador y, debajo, «lote · estado» en
/// una pastilla blanca. Con el teclado abierto la pastilla se oculta: la
/// conversación necesita el alto.
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.solicitud, this.titulo});

  final Solicitud? solicitud;
  final String? titulo;

  /// Escala de texto máxima de la banda del chat.
  static const double escalaMaximaCabecera = 1.4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = solicitud;
    final nombre = titulo ?? s?.nombreProveedor;
    final teclado = MediaQuery.viewInsetsOf(context).bottom > 0;
    // Con el texto al 200 % la banda se comía la mitad de la pantalla: su
    // escala se limita para que la conversación conserve el alto.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: escalaMaximaCabecera,
      child: CabeceraPaginaCliente(
        titulo: nombre ?? l10n.chatTitulo,
        pastillas: [
          if (s != null && !teclado)
            PastillaCabecera(
              l10n.chatCabecera(s.lote.nombre, s.estado.etiqueta.toLowerCase()),
              icono: Icons.landscape_outlined,
            ),
        ],
      ),
    );
  }
}

/// Registra este chat como abierto: el revisor en primer plano no suena por
/// un mensaje de la solicitud que ya se está leyendo.
class _MarcaChat extends StatelessWidget {
  const _MarcaChat({required this.solicitudId, required this.child});

  final String solicitudId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final id = int.tryParse(solicitudId);
    if (id == null) return child;
    return MarcaPantallaAbierta(
      solicitudId: id,
      pantalla: PantallaDeSolicitud.chat,
      child: SuscripcionASolicitud(
        solicitudId: id,
        conMensajes: true,
        alRecargar: (_) => context.read<ChatCubit>().actualizar(),
        child: child,
      ),
    );
  }
}

class _Cuerpo extends StatefulWidget {
  const _Cuerpo({this.textoInicial});

  final String? textoInicial;

  @override
  State<_Cuerpo> createState() => _CuerpoState();
}

class _CuerpoState extends State<_Cuerpo> {
  late final _campo = TextEditingController(text: widget.textoInicial);
  final _scroll = ScrollController();

  @override
  void dispose() {
    _campo.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final cubit = context.read<ChatCubit>();
    final texto = _campo.text;
    final ok = await cubit.enviar(texto);
    // Solo se vacía el campo si el servidor lo confirmó.
    if (ok && mounted) _campo.clear();
  }

  /// Elige cámara o galería, comprime a menos de 300 KB y envía la foto.
  Future<void> _adjuntar() async {
    final t = AppLocalizations.of(context);
    final origen = await showModalBottomSheet<OrigenFoto>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const ValueKey('chat-foto-camara'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(t.chatFotoCamara),
              onTap: () => Navigator.of(ctx).pop(OrigenFoto.camara),
            ),
            ListTile(
              key: const ValueKey('chat-foto-galeria'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(t.chatFotoGaleria),
              onTap: () => Navigator.of(ctx).pop(OrigenFoto.galeria),
            ),
          ],
        ),
      ),
    );
    if (origen == null || !mounted) return;
    if (origen == OrigenFoto.camara &&
        !await asegurarPermiso(context, PermisoApp.camara)) {
      return;
    }
    if (!mounted) return;
    final cubit = context.read<ChatCubit>();
    final mensajes = ScaffoldMessenger.of(context);
    try {
      final bytes = await context.read<PreparadorFoto>().preparar(origen);
      if (bytes == null) return;
      final ok = await cubit.enviarFoto(bytes);
      if (!ok && mounted && cubit.state.fallo == null) {
        mensajes.showSnackBar(SnackBar(content: Text(t.chatFalloFoto)));
      }
    } on OperacionRechazada catch (e) {
      mensajes.showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  String? _primeroAnterior;

  /// Con mensajes más viejos antepuestos la posición de lectura no salta:
  /// se corrige por lo que creció la lista. Con uno nuevo abajo, se baja.
  void _alCambiarMensajes(ChatEstado estado) {
    final primero = estado.mensajes.firstOrNull?.id;
    final antepuestos =
        _primeroAnterior != null &&
        primero != null &&
        primero != _primeroAnterior &&
        _scroll.hasClients;
    _primeroAnterior = primero;
    if (!antepuestos) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _alFinal());
      return;
    }
    final extentAntes = _scroll.position.maxScrollExtent;
    final pixelsAntes = _scroll.position.pixels;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(
        pixelsAntes + (_scroll.position.maxScrollExtent - extentAntes),
      );
    });
  }

  /// El chat ya se colocó abajo la primera vez; antes de eso no se piden
  /// mensajes viejos (la lista arranca arriba, junto al comienzo).
  bool _yaBajo = false;

  void _alFinal() {
    if (!_scroll.hasClients) return;
    if (!_yaBajo) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
      setState(() => _yaBajo = true);
      return;
    }
    _scroll.animateTo(
      _scroll.position.maxScrollExtent,
      duration: MovimientoCampo.duracion(context, MovimientoCampo.media),
      curve: MovimientoCampo.movimiento,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ChatCubit, ChatEstado>(
      listenWhen: (a, b) => a.mensajes.length != b.mensajes.length,
      listener: (context, estado) => _alCambiarMensajes(estado),
      builder: (context, estado) {
        final cubit = context.read<ChatCubit>();
        if (estado.fase == FaseChat.cargando) return const _Cargando();
        if (estado.fase == FaseChat.error) {
          return EstadoFalla(
            sinConexion: estado.sinConexion,
            queNoCargo: l10n.seguimientoChat2,
            alReintentar: cubit.cargar,
          );
        }
        final conPie = estado.cursorAntes != null || estado.errorAnteriores;
        final margen = EspaciadoCampo.margenLateral(
          MediaQuery.sizeOf(context).width,
        );
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                if (estado.sinConexion)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      margen,
                      EspaciadoCampo.s,
                      margen,
                      0,
                    ),
                    child: AvisoMarketplace(
                      tono: TonoAviso.alerta,
                      icono: Icons.wifi_off_rounded,
                      mensaje: AppLocalizations.of(
                        context,
                      ).chatSinConexionAviso,
                    ),
                  ),
                Expanded(
                  child: estado.mensajes.isEmpty && estado.pendiente == null
                      ? EstadoVacioMarketplace(
                          icono: Icons.chat_bubble_outline_rounded,
                          ilustracion: IlustracionCampo.vacioChat,
                          titulo: AppLocalizations.of(context).chatVacioTitulo,
                          detalle: AppLocalizations.of(
                            context,
                          ).chatVacioDetalle,
                        )
                      : CargaAlFinalCampo(
                          hayMas: _yaBajo && estado.cursorAntes != null,
                          ocupado: estado.cargandoAnteriores,
                          conError: estado.errorAnteriores,
                          alCargarMas: cubit.cargarAnteriores,
                          alInicio: true,
                          child: ListView.separated(
                            controller: _scroll,
                            padding: EdgeInsets.symmetric(
                              horizontal: margen,
                              vertical: EspaciadoCampo.l,
                            ),
                            itemCount:
                                estado.mensajes.length +
                                (conPie ? 1 : 0) +
                                (estado.pendiente == null ? 0 : 1),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: EspaciadoCampo.s),
                            itemBuilder: (context, k) {
                              if (conPie && k == 0) {
                                return PieDePaginaCampo(
                                  cargando: estado.cargandoAnteriores,
                                  error: estado.errorAnteriores
                                      ? l10n.chatFalloMensajesAnteriores
                                      : null,
                                  onReintentar: cubit.cargarAnteriores,
                                );
                              }
                              final i = conPie ? k - 1 : k;
                              if (i == estado.mensajes.length) {
                                return _MensajePendiente(
                                  texto: estado.pendiente!,
                                );
                              }
                              final m = estado.mensajes[i];
                              final nuevoDia =
                                  i == 0 ||
                                  !_mismoDia(
                                    estado.mensajes[i - 1].creadoEn,
                                    m.creadoEn,
                                  );
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (nuevoDia) _SeparadorDia(dia: m.creadoEn),
                                  _Mensaje(mensaje: m),
                                ],
                              );
                            },
                          ),
                        ),
                ),
                _Redactor(
                  estado: estado,
                  campo: _campo,
                  alEnviar: _enviar,
                  alAdjuntar: _adjuntar,
                  margen: margen,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

bool _mismoDia(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// «HOY» o la fecha, en mono, centrada entre los mensajes de cada día.
class _SeparadorDia extends StatelessWidget {
  const _SeparadorDia({required this.dia});

  final DateTime dia;

  @override
  Widget build(BuildContext context) {
    final hoy = DateTime.now();
    final texto = _mismoDia(dia, hoy)
        ? AppLocalizations.of(context).chatHoy
        : FormatoMarketplace.fechaCorta(dia).toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
      child: Center(
        child: Text(
          texto,
          style: TipografiaCampo.etiquetaMono.copyWith(
            color: context.paleta.textoSecundario,
          ),
        ),
      ),
    );
  }
}

/// El mensaje propio que aún viaja al servidor, con «Enviando…» en la hora.
class _MensajePendiente extends StatelessWidget {
  const _MensajePendiente({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BurbujaTextoChatCampo(
      texto: texto,
      propio: true,
      pendiente: true,
      hora: '',
      etiquetaSemantica: '${t.chatAutorTu}: $texto. ${t.componentesEnviando}',
    );
  }
}

/// Un mensaje según su tipo: texto, foto o evento del sistema.
class _Mensaje extends StatelessWidget {
  const _Mensaje({required this.mensaje});

  final MensajeChat mensaje;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final hora = FormatoMarketplace.hora(mensaje.creadoEn);
    final autor = mensaje.propio ? t.chatAutorTu : t.chatAutorOperador;
    switch (mensaje.tipo) {
      case TipoMensajeChat.sistema:
        return EventoSistemaChatCampo(texto: mensaje.texto);
      case TipoMensajeChat.foto:
        final ruta = mensaje.ruta;
        return BurbujaFotoChatCampo(
          propio: mensaje.propio,
          hora: hora,
          pie: mensaje.texto,
          etiquetaSemantica: t.chatFotoSemantica(autor, hora, mensaje.texto),
          foto: ruta == null
              ? const SizedBox.shrink()
              : FotoRemota(
                  ruta: ruta,
                  ancho: BurbujaFotoChatCampo.ancho,
                  alto: BurbujaFotoChatCampo.ancho * 0.75,
                  etiqueta: t.chatFotoSemantica(autor, hora, mensaje.texto),
                ),
        );
      case TipoMensajeChat.texto:
        return BurbujaTextoChatCampo(
          texto: mensaje.texto,
          propio: mensaje.propio,
          hora: hora,
          etiquetaSemantica: t.chatMensajeSemantica(autor, hora, mensaje.texto),
        );
    }
  }
}

class _Redactor extends StatelessWidget {
  const _Redactor({
    required this.estado,
    required this.campo,
    required this.alEnviar,
    required this.alAdjuntar,
    required this.margen,
  });

  final ChatEstado estado;
  final TextEditingController campo;
  final VoidCallback alEnviar;
  final VoidCallback alAdjuntar;
  final double margen;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    if (estado.soloLectura) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.all(margen),
          child: AvisoMarketplace(
            key: const ValueKey('chat-solo-lectura'),
            icono: Icons.lock_outline_rounded,
            mensaje: AppLocalizations.of(context).chatCerradoAviso,
          ),
        ),
      );
    }
    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(
          margen,
          EspaciadoCampo.s,
          margen,
          EspaciadoCampo.s,
        ),
        decoration: BoxDecoration(
          color: paleta.fondo,
          border: Border(top: BorderSide(color: paleta.borde)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (estado.fallo != null)
              Padding(
                padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    switch (estado.fallo!) {
                      FalloMensaje.sinConexion => AppLocalizations.of(
                        context,
                      ).chatFalloSinConexion,
                      FalloMensaje.cerrado => AppLocalizations.of(
                        context,
                      ).chatFalloCerrado,
                      FalloMensaje.desconocido => AppLocalizations.of(
                        context,
                      ).chatFalloDesconocido,
                    },
                    key: const ValueKey('chat-fallo'),
                    style: TipografiaCampo.cuerpoSecundario.copyWith(
                      color: paleta.error,
                    ),
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  key: const ValueKey('chat-adjuntar'),
                  tooltip: AppLocalizations.of(context).chatAdjuntar,
                  constraints: const BoxConstraints(
                    minWidth: ObjetivoTactilCampo.guantes,
                    minHeight: ObjetivoTactilCampo.guantes,
                  ),
                  onPressed: estado.enviando ? null : alAdjuntar,
                  icon: const Icon(Icons.add_a_photo_outlined),
                ),
                Expanded(
                  child: TextField(
                    key: const ValueKey('chat-campo'),
                    controller: campo,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context).chatEscribe,
                      counterText: '',
                      filled: true,
                      fillColor: paleta.superficie,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(RadioCampo.capsula),
                        borderSide: BorderSide(color: paleta.bordeFuerte),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                Semantics(
                  button: true,
                  label: estado.enviando
                      ? AppLocalizations.of(context).chatEnviando
                      : AppLocalizations.of(context).chatEnviarSemantica,
                  excludeSemantics: true,
                  child: IconButton.filled(
                    key: const ValueKey('chat-enviar'),
                    tooltip: AppLocalizations.of(context).chatEnviar,
                    constraints: const BoxConstraints(
                      minWidth: ObjetivoTactilCampo.guantes,
                      minHeight: ObjetivoTactilCampo.guantes,
                    ),
                    onPressed: estado.enviando ? null : alEnviar,
                    icon: const Icon(Icons.arrow_upward_rounded),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(EspaciadoCampo.l),
    child: EsqueletoBurbujasChat(),
  );
}
