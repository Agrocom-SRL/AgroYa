import 'package:flutter/semantics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/menu_acciones_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import 'hoja_reportar.dart';
import 'moderacion_cubit.dart';
import 'textos_moderacion.dart';

/// Reporta un mensaje o una foto de la otra parte: hoja de motivos y, si sale,
/// un aviso. [alReportado] marca el mensaje como reportado en el chat;
/// [alRefrescar] vuelve a leer el chat cuando el servidor dice que cambió.
/// Devuelve `true` si el reporte se envió.
Future<bool> reportarMensajeDelChat(
  BuildContext context, {
  required int mensajeId,
  required bool esFoto,
  required VoidCallback alReportado,
  required VoidCallback alRefrescar,
}) async {
  final t = AppLocalizations.of(context);
  final cubit = context.read<ModeracionChatCubit>();
  final mensajes = ScaffoldMessenger.of(context);
  final ok = await mostrarHojaReporte(
    context,
    titulo: esFoto
        ? t.moderacionReportarMensajeFoto
        : t.moderacionTituloReportarMensaje,
    enviar: (motivo, detalle) async {
      final r = await cubit.reportarMensaje(
        mensajeId,
        motivo: motivo,
        detalle: detalle,
        consentimiento: true,
      );
      if (r == ResultadoModeracion.chatCerrado ||
          r == ResultadoModeracion.noEncontrado) {
        alRefrescar();
      }
      return r;
    },
  );
  if (!ok) return false;
  alReportado();
  mensajes
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t.moderacionReporteEnviado)));
  return true;
}

/// Reporta la conversación entera: soporte la lee como prueba. [titulo] cambia
/// el de la hoja («Reclamar a soporte» en un trabajo terminado). Devuelve `true` si se envió.
Future<bool> reportarConversacionDelChat(
  BuildContext context, {
  String? titulo,
  required VoidCallback alRefrescar,
}) async {
  final t = AppLocalizations.of(context);
  final cubit = context.read<ModeracionChatCubit>();
  final mensajes = ScaffoldMessenger.of(context);
  final ok = await mostrarHojaReporte(
    context,
    titulo: titulo ?? t.moderacionTituloReportarConversacion,
    enviar: (motivo, detalle) async {
      final r = await cubit.reportarConversacion(
        motivo: motivo,
        detalle: detalle,
        consentimiento: true,
      );
      if (r == ResultadoModeracion.chatCerrado ||
          r == ResultadoModeracion.noEncontrado) {
        alRefrescar();
      }
      return r;
    },
  );
  if (!ok) return false;
  mensajes
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t.moderacionReporteEnviado)));
  return true;
}

/// Pide confirmar el bloqueo explicando su efecto y, si se confirma, bloquea
/// y refresca el chat (que el servidor deja cerrado). Devuelve `true` si se
/// bloqueó.
Future<bool> bloquearDesdeElChat(
  BuildContext context, {
  required VoidCallback alRefrescar,
}) async {
  final t = AppLocalizations.of(context);
  final cubit = context.read<ModeracionChatCubit>();
  final confirmado = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      key: const ValueKey('bloquear-dialogo'),
      title: Text(t.moderacionBloquearTitulo),
      content: Text(t.moderacionBloquearExplicacion),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(c).pop(false),
          child: Text(t.ajustesCancelar),
        ),
        TextButton(
          key: const ValueKey('bloquear-confirmar'),
          onPressed: () => Navigator.of(c).pop(true),
          style: TextButton.styleFrom(foregroundColor: c.paleta.error),
          child: Text(t.moderacionBloquearConfirmar),
        ),
      ],
    ),
  );
  if (confirmado != true || !context.mounted) return false;
  final mensajes = ScaffoldMessenger.of(context);
  final r = await cubit.bloquear();
  if (r == ResultadoModeracion.ok || r == ResultadoModeracion.chatCerrado) {
    alRefrescar();
  }
  mensajes
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          r == ResultadoModeracion.ok
              ? t.moderacionBloqueado
              : textoErrorModeracion(t, r),
        ),
      ),
    );
  return r == ResultadoModeracion.ok;
}

/// Deshace el bloqueo [bloqueoId] y refresca el chat. Devuelve `true` si se
/// deshizo.
Future<bool> desbloquearDesdeElChat(
  BuildContext context, {
  required int bloqueoId,
  required VoidCallback alRefrescar,
}) async {
  final t = AppLocalizations.of(context);
  final cubit = context.read<ModeracionChatCubit>();
  final mensajes = ScaffoldMessenger.of(context);
  final r = await cubit.desbloquear(bloqueoId);
  if (r == ResultadoModeracion.ok || r == ResultadoModeracion.noEncontrado) {
    alRefrescar();
  }
  mensajes
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          r == ResultadoModeracion.ok
              ? t.moderacionDesbloqueado
              : textoErrorModeracion(t, r),
        ),
      ),
    );
  return r == ResultadoModeracion.ok;
}

/// El menú «⋯» de la cabecera del chat: «Reportar conversación» y «Bloquear».
/// Solo ofrece lo que el servidor permite; sin ninguna acción no ocupa lugar.
class MenuModeracionChat extends StatelessWidget {
  const MenuModeracionChat({
    required this.puedeReportar,
    required this.puedeBloquear,
    required this.alReportar,
    required this.alBloquear,
    super.key,
  });

  final bool puedeReportar;
  final bool puedeBloquear;
  final VoidCallback alReportar;
  final VoidCallback alBloquear;

  @override
  Widget build(BuildContext context) {
    if (!puedeReportar && !puedeBloquear) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    return MenuAccionesCampo(
      key: const ValueKey('chat-menu-moderacion'),
      tooltip: t.moderacionMenu,
      colorIcono: context.paleta.sobreCabecera,
      acciones: [
        if (puedeReportar)
          AccionMenuCampo(
            clave: const ValueKey('chat-reportar-conversacion'),
            texto: t.moderacionReportarConversacion,
            icono: Icons.flag_outlined,
            onElegir: alReportar,
          ),
        if (puedeBloquear)
          AccionMenuCampo(
            clave: const ValueKey('chat-bloquear'),
            texto: t.moderacionBloquear,
            icono: Icons.block_rounded,
            destructiva: true,
            onElegir: alBloquear,
          ),
      ],
    );
  }
}

/// Envuelve la burbuja de un mensaje de la otra parte: con [puedeReportar]
/// (y sin [reportadoPorMi]) una pulsación larga (o la acción de
/// accesibilidad) ofrece «Reportar»; con [reportadoPorMi] dice «Ya reportaste
/// este mensaje» bajo la burbuja.
class MensajeModerable extends StatelessWidget {
  const MensajeModerable({
    required this.child,
    required this.puedeReportar,
    required this.reportadoPorMi,
    required this.alReportar,
    this.esFoto = false,
    super.key,
  });

  final Widget child;
  final bool puedeReportar;
  final bool reportadoPorMi;
  final bool esFoto;
  final VoidCallback alReportar;

  Future<void> _ofrecer(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final elegir = await showModalBottomSheet<bool>(
      context: context,
      builder: (c) => SafeArea(
        child: ListTile(
          key: const ValueKey('mensaje-reportar'),
          leading: const Icon(Icons.flag_outlined),
          title: Text(
            esFoto
                ? t.moderacionReportarMensajeFoto
                : t.moderacionReportarMensaje,
          ),
          onTap: () => Navigator.of(c).pop(true),
        ),
      ),
    );
    if (elegir == true && context.mounted) alReportar();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final reportable = puedeReportar && !reportadoPorMi;
    Widget cuerpo = child;
    if (reportable) {
      cuerpo = Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(
            label: esFoto
                ? t.moderacionReportarMensajeFoto
                : t.moderacionReportarMensaje,
          ): alReportar,
        },
        child: GestureDetector(
          behavior: HitTestBehavior.deferToChild,
          onLongPress: () => _ofrecer(context),
          child: cuerpo,
        ),
      );
    }
    if (!reportadoPorMi) return cuerpo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cuerpo,
        Padding(
          padding: const EdgeInsets.only(
            top: EspaciadoCampo.xs,
            left: EspaciadoCampo.s,
          ),
          child: Text(
            t.moderacionYaReportasteMensaje,
            key: const ValueKey('mensaje-ya-reportado'),
            style: TipografiaCampo.metadato.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
        ),
      ],
    );
  }
}

/// Un mensaje que soporte ocultó: texto atenuado, sin foto ni pie.
class MensajeOcultoChat extends StatelessWidget {
  const MensajeOcultoChat({required this.propio, super.key});

  final bool propio;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Align(
      alignment: propio ? Alignment.centerRight : Alignment.centerLeft,
      child: Semantics(
        container: true,
        label: t.moderacionMensajeOculto,
        excludeSemantics: true,
        child: Container(
          key: const ValueKey('mensaje-oculto'),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.8,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: EspaciadoCampo.m,
            vertical: EspaciadoCampo.s,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: paleta.borde),
            borderRadius: BorderRadius.circular(RadioCampo.media),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.visibility_off_outlined,
                size: 18,
                color: paleta.textoSecundario,
              ),
              const SizedBox(width: EspaciadoCampo.s),
              Flexible(
                child: Text(
                  t.moderacionMensajeOculto,
                  style: TipografiaCampo.cuerpoSecundario.copyWith(
                    color: paleta.textoSecundario,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
