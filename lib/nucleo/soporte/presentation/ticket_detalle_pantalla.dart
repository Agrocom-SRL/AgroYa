import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/dominio/falla.dart';
import '../../marketplace/foto_preparador.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../marketplace/ui/estado_error_marketplace.dart';
import '../../marketplace/ui/formato_marketplace.dart';
import '../../ui/componentes/boton_primario_campo.dart';
import '../../ui/componentes/esqueleto_campo.dart';
import '../../ui/componentes/esqueleto_formas_campo.dart';
import '../../ui/componentes/galeria_fotos_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/componentes/visor_fotos_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/soporte.dart';
import 'ticket_detalle_cubit.dart';
import 'widgets_soporte.dart';

/// El ticket con su conversación: el mensaje original y las respuestas de
/// soporte y de la persona, con sus capturas. Responde con texto y capturas
/// mientras no esté cerrado, lo cierra («Marcar como resuelto») y lo reabre
/// mientras el servidor lo permite (`reabrible_hasta`). Todo es en línea.
class TicketDetallePantalla extends StatelessWidget {
  const TicketDetallePantalla({
    required this.ticketId,
    this.reloj = DateTime.now,
    super.key,
  });

  final int ticketId;
  final DateTime Function() reloj;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => TicketDetalleCubit(
      context.read<SoporteRepositorio>(),
      context.read<PreparadorFoto>(),
      ticketId,
    )..cargar(),
    child: _Vista(reloj: reloj),
  );
}

class _Vista extends StatefulWidget {
  const _Vista({required this.reloj});

  final DateTime Function() reloj;

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> {
  final _respuesta = TextEditingController();
  final _clave = GlobalKey<FormState>();

  @override
  void dispose() {
    _respuesta.dispose();
    super.dispose();
  }

  Future<void> _responder() async {
    if (!(_clave.currentState?.validate() ?? false)) return;
    final ok = await context.read<TicketDetalleCubit>().responder(
      _respuesta.text,
    );
    if (ok && mounted) _respuesta.clear();
  }

  Future<void> _cerrar() async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<TicketDetalleCubit>();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.soporteCerrarTitulo),
        content: Text(t.soporteCerrarAviso),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.soporteCancelar),
          ),
          TextButton(
            key: const Key('soporte-confirmar-cerrar'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t.soporteCerrarConfirmar),
          ),
        ],
      ),
    );
    if (confirmado == true) await cubit.cerrar();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<TicketDetalleCubit>();
    final estado = context.watch<TicketDetalleCubit>().state;
    final ticket = estado.ticket;
    final ahora = widget.reloj();

    Widget cuerpo;
    Widget? pie;
    if (ticket == null) {
      cuerpo = estado.cargando
          ? const _Esqueleto()
          : _ErrorCarga(falla: estado.falla, alReintentar: cubit.cargar);
    } else {
      cuerpo = _Conversacion(
        ticket: ticket,
        estado: estado,
        ahora: ahora,
        respuesta: _respuesta,
        clave: _clave,
        alCerrar: _cerrar,
      );
      if (!ticket.cerrado) {
        pie = BotonPrimarioCampo(
          key: const Key('soporte-responder'),
          tono: PaginaPerfilCampo.tonoPrincipal(context),
          texto: t.soporteResponderEnviar,
          enviando: estado.accion == AccionTicket.responder,
          onPressed: estado.ocupado ? null : _responder,
        );
      } else if (ticket.puedeReabrir(ahora)) {
        pie = BotonPrimarioCampo(
          key: const Key('soporte-reabrir'),
          tono: PaginaPerfilCampo.tonoPrincipal(context),
          texto: t.soporteReabrir,
          icono: Icons.lock_open_rounded,
          enviando: estado.accion == AccionTicket.reabrir,
          onPressed: estado.ocupado ? null : cubit.reabrir,
        );
      }
    }
    return PaginaPerfilCampo(
      titulo: t.soporteDetalleTitulo,
      etiquetaVolver: t.componentesVolver,
      cuerpo: cuerpo,
      pie: pie,
    );
  }
}

class _Esqueleto extends StatelessWidget {
  const _Esqueleto();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: PaginaPerfilCampo.relleno,
    child: EsqueletoPantallaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SuperficieEsqueletoCampo(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EsqueletoLineaCampo(TipografiaCampo.tituloTarjeta, ancho: 220),
                const SizedBox(height: EspaciadoCampo.s),
                EsqueletoLineaCampo(
                  TipografiaCampo.cuerpoSecundario,
                  ancho: 150,
                ),
                const SizedBox(height: EspaciadoCampo.m),
                const EsqueletoCampo(
                  ancho: 96,
                  alto: 28,
                  radio: RadioCampo.capsula,
                ),
              ],
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          SuperficieEsqueletoCampo(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario),
                const SizedBox(height: EspaciadoCampo.s),
                EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario),
                const SizedBox(height: EspaciadoCampo.s),
                EsqueletoLineaCampo(
                  TipografiaCampo.cuerpoSecundario,
                  ancho: 120,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ErrorCarga extends StatelessWidget {
  const _ErrorCarga({required this.falla, required this.alReintentar});

  final FallaMarketplace? falla;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final f = falla;
    // Un ticket que no existe o no es tuyo trae su mensaje del servidor.
    final detalle = f is OperacionRechazada && f.mensaje.trim().isNotEmpty
        ? f.mensaje
        : t.soporteDetalleError;
    return EstadoErrorMarketplace(
      titulo: t.soporteDetalleTitulo,
      detalle: f is SinConexion ? t.soporteErrorSinRed : detalle,
      sinConexion: f is SinConexion,
      onReintentar: alReintentar,
    );
  }
}

class _Conversacion extends StatelessWidget {
  const _Conversacion({
    required this.ticket,
    required this.estado,
    required this.ahora,
    required this.respuesta,
    required this.clave,
    required this.alCerrar,
  });

  final TicketSoporte ticket;
  final TicketDetalleEstado estado;
  final DateTime ahora;
  final TextEditingController respuesta;
  final GlobalKey<FormState> clave;
  final VoidCallback alCerrar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<TicketDetalleCubit>();
    final paleta = context.paleta;
    final suyo = ticket.app == 'operador'
        ? AutorTicket.proveedor
        : AutorTicket.cliente;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        _Cabecera(ticket: ticket),
        if (ticket.estado == EstadoTicket.respondido) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(
            key: const Key('soporte-aviso-respondido'),
            mensaje: t.soporteAvisoRespondido,
            icono: Icons.mark_chat_unread_outlined,
          ),
        ],
        const SizedBox(height: PaginaPerfilCampo.separacion),
        _Burbuja(
          key: const Key('soporte-mensaje-original'),
          autor: suyo,
          texto: ticket.detalle,
          fecha: ticket.creadoEn,
          capturas: ticket.capturas,
        ),
        for (final m in ticket.mensajes) ...[
          const SizedBox(height: EspaciadoCampo.m),
          _Burbuja(
            key: Key('soporte-mensaje-${m.id}'),
            autor: m.autor,
            texto: m.texto,
            fecha: m.creadoEn,
            capturas: m.capturas,
          ),
        ],
        const SizedBox(height: PaginaPerfilCampo.separacion),
        if (ticket.cerrado)
          _PieCerrado(ticket: ticket, ahora: ahora)
        else ...[
          Form(
            key: clave,
            child: CampoFormularioMarketplace(
              key: const Key('soporte-respuesta'),
              estilo: EstiloCampo.limpio,
              icono: Icons.reply_rounded,
              etiqueta: t.soporteResponderCampo,
              controller: respuesta,
              enabled: !estado.ocupado,
              minLines: 2,
              maxLines: 6,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? t.soporteResponderVacio : null,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          SelectorDeCapturas(
            capturas: estado.capturas,
            deshabilitado: estado.ocupado,
            alAgregar: cubit.agregarCaptura,
            alQuitar: cubit.quitarCaptura,
          ),
          const SizedBox(height: EspaciadoCampo.m),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('soporte-cerrar'),
              onPressed: estado.ocupado ? null : alCerrar,
              style: TextButton.styleFrom(
                foregroundColor: paleta.acentoTexto,
                minimumSize: const Size(
                  ObjetivoTactilCampo.minimo,
                  ObjetivoTactilCampo.minimo,
                ),
                textStyle: TipografiaCampo.etiquetaCampo,
              ),
              icon: estado.accion == AccionTicket.cerrar
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline_rounded, size: 20),
              label: Text(t.soporteCerrarAccion),
            ),
          ),
        ],
        if (estado.fallaAccion != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              key: const Key('soporte-accion-error'),
              mensaje: TextosSoporte.falla(t, estado.fallaAccion!),
              tono: estado.fallaAccion is SinConexion
                  ? TonoAviso.alerta
                  : TonoAviso.error,
              icono: estado.fallaAccion is SinConexion
                  ? Icons.wifi_off_rounded
                  : null,
            ),
          ),
        ],
      ],
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.ticket});

  final TicketSoporte ticket;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final app = ticket.app == null ? null : TextosSoporte.app(t, ticket.app!);
    final version = ticket.versionApp;
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              ticket.asunto,
              key: const Key('soporte-detalle-asunto'),
              style: TipografiaCampo.tituloTarjeta.copyWith(
                color: paleta.texto,
              ),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            '${t.soporteTicketNumero(ticket.id)} · '
            '${TextosSoporte.categoria(t, ticket.categoria)}',
            style: EscalaPaginaCampo.secundario(context),
          ),
          if (app != null)
            Text(
              version == null
                  ? t.soporteMetaAppSinVersion(app)
                  : t.soporteMetaApp(app, version),
              style: EscalaPaginaCampo.secundario(context),
            ),
          const SizedBox(height: EspaciadoCampo.m),
          ChipEstadoTicket(ticket.estado),
        ],
      ),
    );
  }
}

class _Burbuja extends StatelessWidget {
  const _Burbuja({
    required this.autor,
    required this.texto,
    required this.fecha,
    required this.capturas,
    super.key,
  });

  final AutorTicket autor;
  final String texto;
  final DateTime fecha;
  final List<CapturaTicket> capturas;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final deSoporte = autor.esSoporte;
    final nombre = deSoporte ? t.soporteAutorSoporte : t.soporteAutorTu;
    final cuando =
        '${FormatoMarketplace.fechaCorta(fecha)} ${FormatoMarketplace.hora(fecha)}';
    final fotos = [
      for (final (i, c) in capturas.indexed)
        FotoGaleriaCampo(
          imagen: (ajuste) => CapturaRemota(
            ruta: c.urlMedia,
            descripcion: t.soporteCapturaDescripcion(i + 1),
            lado: null,
            ajuste: ajuste,
          ),
          descripcion: t.soporteCapturaDescripcion(i + 1),
        ),
    ];
    return Align(
      alignment: deSoporte
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.92,
        ),
        child: Semantics(
          container: true,
          label: t.soporteMensajeSemantica(nombre, cuando, texto),
          child: Container(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            decoration: BoxDecoration(
              color: deSoporte ? paleta.acentoContenedor : paleta.superficie,
              borderRadius: BorderRadius.circular(RadioCampo.media),
              border: Border.all(color: paleta.bordeTarjeta),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    '$nombre · $cuando',
                    style: TipografiaCampo.etiquetaCampo.copyWith(
                      color: deSoporte
                          ? paleta.sobreAcentoContenedor
                          : paleta.textoSecundario,
                    ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.xs),
                Text(
                  texto,
                  style: TipografiaCampo.cuerpo.copyWith(
                    color: deSoporte
                        ? paleta.sobreAcentoContenedor
                        : paleta.texto,
                  ),
                ),
                if (fotos.isNotEmpty) ...[
                  const SizedBox(height: EspaciadoCampo.m),
                  Wrap(
                    spacing: EspaciadoCampo.s,
                    runSpacing: EspaciadoCampo.s,
                    children: [
                      for (final (i, c) in capturas.indexed)
                        Semantics(
                          button: true,
                          label: t.soporteVerCaptura(i + 1),
                          excludeSemantics: true,
                          onTap: () => abrirVisorFotosCampo(
                            context,
                            fotos: fotos,
                            inicial: i,
                          ),
                          child: GestureDetector(
                            key: Key('soporte-captura-${c.id}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => abrirVisorFotosCampo(
                              context,
                              fotos: fotos,
                              inicial: i,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                RadioCampo.cuadro,
                              ),
                              child: CapturaRemota(
                                ruta: c.urlMiniatura,
                                descripcion: t.soporteCapturaDescripcion(i + 1),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PieCerrado extends StatelessWidget {
  const _PieCerrado({required this.ticket, required this.ahora});

  final TicketSoporte ticket;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cerrado = ticket.cerradoEn;
    final hasta = ticket.reabribleHasta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cerrado != null)
          Text(
            t.soporteCerradoEl(FormatoMarketplace.fechaLarga(cerrado)),
            key: const Key('soporte-cerrado-el'),
            style: EscalaPaginaCampo.cuerpo(context),
          ),
        const SizedBox(height: EspaciadoCampo.xs),
        if (ticket.puedeReabrir(ahora) && hasta != null)
          Text(
            t.soporteReabribleHasta(FormatoMarketplace.fechaLarga(hasta)),
            key: const Key('soporte-reabrible-hasta'),
            style: EscalaPaginaCampo.secundario(context),
          )
        else
          AvisoMarketplace(
            key: const Key('soporte-no-reabrible'),
            mensaje: t.soporteYaNoReabrible,
          ),
      ],
    );
  }
}
