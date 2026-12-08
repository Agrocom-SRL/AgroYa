import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/presentation/marca_pantalla_abierta.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/cabecera_verde_campo.dart';
import 'package:agroya/nucleo/ui/componentes/carga_al_final_campo.dart';
import 'package:agroya/nucleo/ui/componentes/chat_campo.dart';
import 'package:agroya/nucleo/ui/componentes/esqueleto_formas_campo.dart';
import 'package:agroya/nucleo/ui/componentes/ilustracion_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/chat_cubit.dart';

/// Chat de mensajes con el cliente de una solicitud adjudicada, con el
/// aspecto del chat del cliente: barra con título y lote, mensajes por día
/// con su separador, burbujas compartidas (`BurbujaTextoChatCampo`) y el
/// redactor al pie, con el campo en píldora y el envío circular de 56.
class ChatPantalla extends StatelessWidget {
  const ChatPantalla({
    required this.solicitudId,
    this.titulo,
    this.subtitulo,
    this.textoInicial,
    super.key,
  });

  final int solicitudId;

  /// Título de la barra; por omisión, «Chat con el cliente».
  final String? titulo;

  /// Línea bajo el título (el lote del servicio), si se conoce.
  final String? subtitulo;

  /// Texto que ya está escrito en el campo al abrir, editable: la oferta
  /// citada al preguntar por un precio. No se envía solo.
  final String? textoInicial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final puedeVolver = Navigator.of(context).canPop();
    return BlocProvider(
      create: (context) {
        final cuenta = context.read<CuentaProveedorRepositorio?>();
        return ChatCubit(
            context.read<MensajesRepositorio>(),
            solicitudId,
            l10n,
            puente: context.read<PuenteSocket?>(),
            proveedorId: cuenta == null
                ? null
                : () async => (await cuenta.estado()).proveedorId,
          )
          ..iniciar()
          ..seguirEnVivo();
      },
      child: MarcaPantallaAbierta(
        solicitudId: solicitudId,
        pantalla: PantallaDeSolicitud.chat,
        child: Builder(
          builder: (context) => SuscripcionASolicitud(
            solicitudId: solicitudId,
            conMensajes: true,
            alRecargar: (_) => context.read<ChatCubit>().refrescar(),
            child: Scaffold(
              backgroundColor: paleta.fondo,
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // La cabecera de pasto de las páginas del operador (sólida en el
                  // oscuro de campo): en la banda solo el título y, debajo, el lote
                  // en una pastilla blanca, que se lee sobre el pasto.
                  CabeceraVerdeCampo(
                    titulo: titulo ?? l10n.proveedorNegociacionChatConCliente,
                    alVolver: puedeVolver
                        ? () => Navigator.of(context).maybePop()
                        : null,
                    etiquetaVolver: l10n.proveedorNegociacionVolver,
                    ladoVolver: paleta.esCampo
                        ? ObjetivoTactilCampo.campo
                        : ObjetivoTactilCampo.guantes,
                    conPasto: true,
                    pie: subtitulo == null
                        ? null
                        : Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: ChipEstadoMarketplace(
                              key: const ValueKey('chat-lote'),
                              etiqueta: subtitulo!,
                              etiquetaSemantica: subtitulo,
                              tono: TonoEstado.sobreFoto,
                              icono: Icons.landscape_outlined,
                            ),
                          ),
                  ),
                  Expanded(child: ChatVista(textoInicial: textoInicial)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ChatVista extends StatefulWidget {
  const ChatVista({this.textoInicial, super.key});

  final String? textoInicial;

  @override
  State<ChatVista> createState() => _ChatVistaState();
}

class _ChatVistaState extends State<ChatVista> {
  late final _texto = TextEditingController(text: widget.textoInicial);

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final ok = await context.read<ChatCubit>().enviar(_texto.text);
    // Solo se vacía el campo si el servidor lo confirmó.
    if (ok && mounted) _texto.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ChatCubit, ChatEstado>(
      builder: (context, estado) {
        final mensajes = estado.mensajes;
        final conPie = estado.cursorAntes != null || estado.errorAntes;
        return Column(
          children: [
            if (estado.sinRed)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  EspaciadoCampo.l,
                  EspaciadoCampo.s,
                  EspaciadoCampo.l,
                  0,
                ),
                child: AvisoMarketplace(
                  mensaje: l10n.proveedorNegociacionSinConexionVesLos,
                  tono: TonoAviso.alerta,
                  icono: Icons.wifi_off_rounded,
                ),
              ),
            Expanded(
              child: estado.cargando
                  ? const _Cargando()
                  : mensajes.isEmpty && estado.pendiente == null
                  ? EstadoVacioMarketplace(
                      icono: Icons.chat_bubble_outline_rounded,
                      ilustracion: IlustracionCampo.vacioChat,
                      titulo: l10n.proveedorNegociacionTodaviaHayMensajes,
                      detalle: l10n
                          .proveedorNegociacionEscribeleClienteParaCoordinar,
                    )
                  : CargaAlFinalCampo(
                      // Al revés: el «final» de la lista es el principio
                      // del chat; al llegar ahí se traen los más viejos.
                      hayMas: estado.cursorAntes != null,
                      ocupado: estado.cargandoAntes,
                      conError: estado.errorAntes,
                      alCargarMas: context.read<ChatCubit>().cargarAnteriores,
                      child: ListView.separated(
                        // Al revés: el último mensaje queda abajo, junto al
                        // redactor, sin desplazar a mano.
                        reverse: true,
                        padding: const EdgeInsets.all(EspaciadoCampo.l),
                        itemCount:
                            mensajes.length +
                            (conPie ? 1 : 0) +
                            (estado.pendiente == null ? 0 : 1),
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: EspaciadoCampo.s),
                        itemBuilder: (context, i) {
                          if (estado.pendiente != null) {
                            if (i == 0) {
                              return BurbujaTextoChatCampo(
                                texto: estado.pendiente!,
                                propio: true,
                                pendiente: true,
                                hora: '',
                                etiquetaSemantica:
                                    '${estado.pendiente!}. ${l10n.componentesEnviando}',
                              );
                            }
                            i -= 1;
                          }
                          if (i == mensajes.length) {
                            return PieDePaginaCampo(
                              cargando: estado.cargandoAntes,
                              error: estado.errorAntes
                                  ? l10n.listaPaginadaReintentar
                                  : null,
                              onReintentar: context
                                  .read<ChatCubit>()
                                  .cargarAnteriores,
                            );
                          }
                          final j = mensajes.length - 1 - i;
                          final m = mensajes[j];
                          final nuevoDia =
                              j == 0 ||
                              !_mismoDia(mensajes[j - 1].creadoEn, m.creadoEn);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (nuevoDia) _SeparadorDia(dia: m.creadoEn),
                              _Burbuja(mensaje: m),
                            ],
                          );
                        },
                      ),
                    ),
            ),
            _Redactor(estado: estado, campo: _texto, alEnviar: _enviar),
          ],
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
    final texto = _mismoDia(dia, DateTime.now())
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

class _Burbuja extends StatelessWidget {
  const _Burbuja({required this.mensaje});

  final MensajeChat mensaje;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final propio = mensaje.propio;
    final hora = FormatoMarketplace.hora(mensaje.creadoEn);
    return BurbujaTextoChatCampo(
      texto: mensaje.texto,
      propio: propio,
      hora: hora,
      etiquetaSemantica: l10n.chatMensajeSemantica(
        propio ? l10n.chatAutorTu : l10n.trabajoChatAutorCliente,
        hora,
        mensaje.texto,
      ),
    );
  }
}

/// El pie del chat: el aviso de un envío que falló, y el campo en píldora
/// con el botón de enviar; con el servicio cerrado, solo lectura.
class _Redactor extends StatelessWidget {
  const _Redactor({
    required this.estado,
    required this.campo,
    required this.alEnviar,
  });

  final ChatEstado estado;
  final TextEditingController campo;
  final VoidCallback alEnviar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    if (estado.soloLectura) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          child: AvisoMarketplace(
            key: const ValueKey('chat-solo-lectura'),
            icono: Icons.lock_outline_rounded,
            mensaje: l10n.proveedorNegociacionServicioCerroPuedesLeer,
          ),
        ),
      );
    }
    return SafeArea(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: paleta.fondo,
          border: Border(top: BorderSide(color: paleta.borde)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            EspaciadoCampo.l,
            EspaciadoCampo.s,
            EspaciadoCampo.l,
            EspaciadoCampo.s,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (estado.aviso != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      estado.aviso!,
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
                  Expanded(
                    child: TextField(
                      key: const ValueKey('chat-campo'),
                      controller: campo,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: l10n.proveedorNegociacionEscribeMensaje,
                        counterText: '',
                        filled: true,
                        fillColor: paleta.superficie,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            RadioCampo.capsula,
                          ),
                          borderSide: BorderSide(color: paleta.bordeFuerte),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: EspaciadoCampo.s),
                  IconButton.filled(
                    key: const ValueKey('chat-enviar'),
                    tooltip: l10n.proveedorNegociacionEnviarMensaje,
                    constraints: const BoxConstraints.tightFor(
                      width: ObjetivoTactilCampo.guantes,
                      height: ObjetivoTactilCampo.guantes,
                    ),
                    onPressed: estado.enviando ? null : alEnviar,
                    icon: const Icon(Icons.arrow_upward_rounded),
                  ),
                ],
              ),
            ],
          ),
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
