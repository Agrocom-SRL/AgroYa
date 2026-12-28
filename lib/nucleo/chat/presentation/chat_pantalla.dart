import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import 'package:agroya/nucleo/chat/presentation/chat_cubit.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show OperacionRechazada;
import 'package:agroya/nucleo/marketplace/ui/elegir_foto_chat.dart';
import 'package:agroya/nucleo/marketplace/ui/estado_falla.dart';
import 'package:agroya/nucleo/marketplace/ui/foto_remota.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/moderacion/domain/moderacion.dart';
import 'package:agroya/nucleo/moderacion/presentation/acciones_moderacion.dart';
import 'package:agroya/nucleo/moderacion/presentation/moderacion_cubit.dart';
import 'package:agroya/nucleo/notificaciones/presentation/marca_pantalla_abierta.dart';
import 'package:agroya/nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';
import 'package:agroya/nucleo/ui/componentes/cabecera_chat_campo.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// Lo que la app sabe del servicio para el chat, leído una vez al abrirlo:
/// la cabecera y el proveedor adjudicado (para seguir la conversación en
/// vivo). Cualquiera puede faltar: el chat funciona igual.
class DatosChat {
  const DatosChat({this.titulo, this.detalle, this.proveedorId});

  /// Quién está del otro lado (el nombre del proveedor, para el cliente).
  final String? titulo;

  /// La línea bajo el título: el lote y el estado del servicio.
  final String? detalle;
  final int? proveedorId;
}

/// El chat de un servicio adjudicado, el mismo en las dos apps (ADR 0060,
/// fase 7): cabecera compartida con reportar y bloquear, mensajes por día
/// (texto, foto y eventos del sistema) y el redactor al pie. Los mensajes
/// llegan por el bus de cambios y en vivo; si el envío falla, el texto queda
/// en el campo para reintentar. Cada app solo dice su [lado] y lo que sabe
/// del servicio ([datos]).
class ChatPantalla extends StatefulWidget {
  const ChatPantalla({
    required this.solicitudId,
    required this.lado,
    this.titulo,
    this.detalle,
    this.datos,
    this.textoInicial,
    super.key,
  });

  final String solicitudId;
  final LadoChat lado;

  /// Título fijo de la cabecera; manda sobre el de [datos]. Antes de
  /// adjudicar, el cliente ve el alias del operador («Operador A»).
  final String? titulo;

  /// Línea fija bajo el título; manda sobre la de [datos].
  final String? detalle;

  /// Lee lo que la app sabe del servicio. Si falla o devuelve `null`, la
  /// cabecera queda genérica y no se sigue la conversación en vivo.
  final Future<DatosChat?> Function()? datos;

  /// Texto ya escrito en el campo al abrir, editable: la oferta citada al
  /// preguntar por un precio. No se envía solo.
  final String? textoInicial;

  @override
  State<ChatPantalla> createState() => _ChatPantallaState();
}

class _ChatPantallaState extends State<ChatPantalla> {
  late final Future<DatosChat?> _datos = _leerDatos();
  DatosChat? _cabecera;

  Future<DatosChat?> _leerDatos() async {
    try {
      return await widget.datos?.call();
    } on Object {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _datos.then((d) {
      if (mounted && d != null) setState(() => _cabecera = d);
    });
  }

  Future<int?> _proveedorAdjudicado() async => (await _datos)?.proveedorId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final id = int.tryParse(widget.solicitudId);
    Widget conMarca(Widget hijo) => id == null
        ? hijo
        : MarcaPantallaAbierta(
            solicitudId: id,
            pantalla: PantallaDeSolicitud.chat,
            child: Builder(
              builder: (context) => SuscripcionASolicitud(
                solicitudId: id,
                conMensajes: true,
                alRecargar: (_) => context.read<ChatCubit>().actualizar(),
                child: hijo,
              ),
            ),
          );
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              ChatCubit(
                  repositorio: context.read<ChatRepositorio>(),
                  solicitudId: widget.solicitudId,
                  lado: widget.lado,
                  puente: context.read<PuenteSocket?>(),
                  proveedorId: widget.datos == null
                      ? null
                      : _proveedorAdjudicado,
                )
                ..cargar()
                ..seguirEnVivo(),
        ),
        // Se arma al primer uso: reportar o bloquear.
        BlocProvider(
          create: (context) => ModeracionChatCubit(
            context.read<ModeracionRepositorio>(),
            id ?? 0,
          ),
        ),
      ],
      child: conMarca(
        Scaffold(
          backgroundColor: paleta.fondo,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Cabecera(
                titulo:
                    widget.titulo ??
                    _cabecera?.titulo ??
                    _tituloPorOmision(l10n, widget.lado),
                detalle: widget.detalle ?? _cabecera?.detalle,
              ),
              Expanded(
                child: _Cuerpo(
                  lado: widget.lado,
                  textoInicial: widget.textoInicial,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _tituloPorOmision(AppLocalizations l10n, LadoChat lado) =>
    switch (lado) {
      LadoChat.cliente => l10n.chatTitulo,
      LadoChat.proveedor => l10n.proveedorNegociacionChatConCliente,
    };

/// La cabecera compartida del chat: quién está del otro lado y, debajo,
/// «lote · estado» en una línea, con reportar y bloquear.
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.titulo, this.detalle});

  final String titulo;
  final String? detalle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final navegador = Navigator.of(context);
    return CabeceraChatCampo(
      titulo: titulo,
      detalle: detalle,
      alVolver: navegador.canPop() ? () => navegador.maybePop() : null,
      etiquetaVolver: l10n.proveedorNegociacionVolver,
      ladoVolver: context.paleta.esCampo
          ? ObjetivoTactilCampo.campo
          : ObjetivoTactilCampo.guantes,
      acciones: [
        BlocBuilder<ChatCubit, ChatEstado>(
          buildWhen: (a, b) =>
              a.moderacion.puedeReportar != b.moderacion.puedeReportar ||
              a.moderacion.puedeBloquear != b.moderacion.puedeBloquear,
          builder: (context, estado) => MenuModeracionChat(
            puedeReportar: estado.moderacion.puedeReportar,
            puedeBloquear: estado.moderacion.puedeBloquear,
            alReportar: () => reportarConversacionDelChat(
              context,
              alRefrescar: context.read<ChatCubit>().actualizar,
            ),
            alBloquear: () => bloquearDesdeElChat(
              context,
              alRefrescar: context.read<ChatCubit>().actualizar,
            ),
          ),
        ),
      ],
    );
  }
}

class _Cuerpo extends StatefulWidget {
  const _Cuerpo({required this.lado, this.textoInicial});

  final LadoChat lado;
  final String? textoInicial;

  @override
  State<_Cuerpo> createState() => _CuerpoState();
}

class _CuerpoState extends State<_Cuerpo> {
  late final _campo = TextEditingController(text: widget.textoInicial);

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final ok = await context.read<ChatCubit>().enviar(_campo.text);
    // Solo se vacía el campo si el servidor lo confirmó.
    if (ok && mounted) _campo.clear();
  }

  /// Elige cámara o galería, comprime a menos de 300 KB y envía la foto.
  Future<void> _adjuntar() async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ChatCubit>();
    final mensajes = ScaffoldMessenger.of(context);
    try {
      final bytes = await elegirFotoParaChat(context);
      if (bytes == null) return;
      final ok = await cubit.enviarFoto(bytes);
      if (!ok && mounted && cubit.state.fallo == null) {
        mensajes.showSnackBar(SnackBar(content: Text(l10n.chatFalloFoto)));
      }
    } on OperacionRechazada catch (e) {
      mensajes.showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  String? _aviso(AppLocalizations l10n, ChatEstado estado) =>
      switch (estado.fallo) {
        null => null,
        FalloMensaje.sinConexion => l10n.chatFalloSinConexion,
        FalloMensaje.cerrado => l10n.chatFalloCerrado,
        FalloMensaje.rechazado =>
          estado.motivoFallo ?? l10n.chatFalloDesconocido,
        FalloMensaje.desconocido => l10n.chatFalloDesconocido,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ChatCubit, ChatEstado>(
      builder: (context, estado) {
        final cubit = context.read<ChatCubit>();
        if (estado.fase == FaseChat.cargando) return const CargaChatCampo();
        if (estado.fase == FaseChat.error) {
          return EstadoFalla(
            sinConexion: estado.sinConexion,
            queNoCargo: l10n.seguimientoChat2,
            alReintentar: cubit.cargar,
          );
        }
        final mensajes = estado.mensajes;
        final conPie = estado.cursorAntes != null || estado.errorAnteriores;
        final enVuelo =
            (estado.pendiente == null ? 0 : 1) +
            (estado.fotoPendiente == null ? 0 : 1);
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
                      mensaje: l10n.chatSinConexionAviso,
                    ),
                  ),
                Expanded(
                  child: mensajes.isEmpty && enVuelo == 0
                      ? VacioChatCampo(
                          titulo: estado.soloLectura
                              ? l10n.chatVacioCerradoTitulo
                              : l10n.chatVacioTitulo,
                          detalle: switch (widget.lado) {
                            _ when estado.soloLectura =>
                              l10n.chatVacioCerradoDetalle,
                            LadoChat.cliente => l10n.chatVacioDetalle,
                            LadoChat.proveedor =>
                              l10n.proveedorNegociacionEscribeleClienteParaCoordinar,
                          },
                        )
                      : CargaAlFinalCampo(
                          // Al revés: el «final» de la lista es el principio
                          // del chat; al llegar ahí se traen los más viejos.
                          hayMas: estado.cursorAntes != null,
                          ocupado: estado.cargandoAnteriores,
                          conError: estado.errorAnteriores,
                          alCargarMas: cubit.cargarAnteriores,
                          child: ListView.separated(
                            // Al revés: el último mensaje queda abajo, junto
                            // al redactor, sin desplazar a mano.
                            reverse: true,
                            padding: EdgeInsets.symmetric(
                              horizontal: margen,
                              vertical: EspaciadoCampo.l,
                            ),
                            itemCount:
                                mensajes.length + (conPie ? 1 : 0) + enVuelo,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: EspaciadoCampo.s),
                            itemBuilder: (context, i) {
                              if (estado.fotoPendiente != null) {
                                if (i == 0) {
                                  return _FotoPendiente(
                                    bytes: estado.fotoPendiente!,
                                  );
                                }
                                i -= 1;
                              }
                              if (estado.pendiente != null) {
                                if (i == 0) {
                                  return _MensajePendiente(
                                    texto: estado.pendiente!,
                                  );
                                }
                                i -= 1;
                              }
                              if (i == mensajes.length) {
                                return PieDePaginaCampo(
                                  cargando: estado.cargandoAnteriores,
                                  error: estado.errorAnteriores
                                      ? l10n.chatFalloMensajesAnteriores
                                      : null,
                                  onReintentar: cubit.cargarAnteriores,
                                );
                              }
                              final j = mensajes.length - 1 - i;
                              final m = mensajes[j];
                              final nuevoDia =
                                  j == 0 ||
                                  !SeparadorDiaCampo.mismoDia(
                                    mensajes[j - 1].creadoEn,
                                    m.creadoEn,
                                  );
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (nuevoDia)
                                    SeparadorDiaCampo(dia: m.creadoEn),
                                  _Mensaje(mensaje: m, lado: widget.lado),
                                ],
                              );
                            },
                          ),
                        ),
                ),
                RedactorChatCampo(
                  soloLectura: estado.soloLectura,
                  cerradoPorBloqueo: estado.moderacion.cerradoPorBloqueo,
                  alDesbloquear: estado.moderacion.puedeDesbloquear
                      ? () => desbloquearDesdeElChat(
                          context,
                          bloqueoId: estado.moderacion.bloqueoId!,
                          alRefrescar: cubit.actualizar,
                        )
                      : null,
                  // Sin mensajes no hay conversación que enviar como prueba.
                  alReclamar:
                      estado.moderacion.puedeReportar && mensajes.isNotEmpty
                      ? () => reportarConversacionDelChat(
                          context,
                          titulo: l10n.chatReclamarSoporte,
                          alRefrescar: cubit.actualizar,
                        )
                      : null,
                  enviando: estado.enviando,
                  aviso: _aviso(l10n, estado),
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

/// El mensaje propio que aún viaja al servidor, con «Enviando…» en la hora.
class _MensajePendiente extends StatelessWidget {
  const _MensajePendiente({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BurbujaTextoChatCampo(
      texto: texto,
      propio: true,
      pendiente: true,
      hora: '',
      etiquetaSemantica:
          '${l10n.chatAutorTu}: $texto. ${l10n.componentesEnviando}',
    );
  }
}

/// Mi foto que aún viaja al servidor, con «Enviando…» en la hora.
class _FotoPendiente extends StatelessWidget {
  const _FotoPendiente({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BurbujaFotoChatCampo(
      key: const ValueKey('chat-foto-pendiente'),
      propio: true,
      hora: l10n.componentesEnviando,
      etiquetaSemantica: '${l10n.chatAutorTu}: ${l10n.componentesEnviando}',
      foto: Image.memory(
        bytes,
        width: BurbujaFotoChatCampo.ancho,
        height: BurbujaFotoChatCampo.ancho * 0.75,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Un mensaje según su tipo: texto, foto o evento del sistema.
class _Mensaje extends StatelessWidget {
  const _Mensaje({required this.mensaje, required this.lado});

  final MensajeChat mensaje;
  final LadoChat lado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final propio = mensaje.propio;
    final hora = FormatoMarketplace.hora(mensaje.creadoEn);
    final autor = propio
        ? l10n.chatAutorTu
        : switch (lado) {
            LadoChat.cliente => l10n.chatAutorOperador,
            LadoChat.proveedor => l10n.trabajoChatAutorCliente,
          };
    if (mensaje.oculto && mensaje.tipo != TipoMensajeChat.sistema) {
      return MensajeOcultoChat(propio: propio);
    }
    final cubit = context.read<ChatCubit>();
    final descargar = context.read<ChatRepositorio>().archivo;
    final id = int.tryParse(mensaje.id);
    Widget moderable(Widget burbuja, {bool esFoto = false}) => MensajeModerable(
      puedeReportar: mensaje.puedeReportar && !propio && id != null,
      reportadoPorMi: mensaje.reportadoPorMi,
      esFoto: esFoto,
      alReportar: () => reportarMensajeDelChat(
        context,
        mensajeId: id!,
        esFoto: esFoto,
        alReportado: () => cubit.marcarReportado(mensaje.id),
        alRefrescar: cubit.actualizar,
      ),
      child: burbuja,
    );
    switch (mensaje.tipo) {
      case TipoMensajeChat.sistema:
        return EventoSistemaChatCampo(texto: mensaje.texto);
      case TipoMensajeChat.foto:
        final etiqueta = l10n.chatFotoSemantica(autor, hora, mensaje.texto);
        final ruta = mensaje.ruta;
        return moderable(
          esFoto: true,
          BurbujaFotoChatCampo(
            propio: propio,
            hora: hora,
            pie: mensaje.texto,
            alAbrir: ruta == null
                ? null
                : () => abrirVisorFotosCampo(
                    context,
                    fotos: [
                      FotoGaleriaCampo(
                        descripcion: etiqueta,
                        imagen: (ajuste) => FotoRemota(
                          ruta: ruta,
                          descargar: descargar,
                          ajuste: ajuste,
                          conMarco: false,
                        ),
                      ),
                    ],
                  ),
            etiquetaSemantica: etiqueta,
            foto: ruta == null
                ? const SizedBox.shrink()
                : FotoRemota(
                    ruta: ruta,
                    descargar: descargar,
                    ancho: BurbujaFotoChatCampo.ancho,
                    alto: BurbujaFotoChatCampo.ancho * 0.75,
                    etiqueta: etiqueta,
                  ),
          ),
        );
      case TipoMensajeChat.texto:
        return moderable(
          BurbujaTextoChatCampo(
            texto: mensaje.texto,
            propio: propio,
            hora: hora,
            etiquetaSemantica: l10n.chatMensajeSemantica(
              autor,
              hora,
              mensaje.texto,
            ),
          ),
        );
    }
  }
}
