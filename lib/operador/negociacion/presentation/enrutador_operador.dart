import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/soporte/presentation/ticket_detalle_pantalla.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/chat_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_detalle_pantalla.dart';

/// Decide qué pantalla abre cada notificación, aviso de la bandeja o alarma
/// del operador. Los destinos salen de lo que trae el servidor
/// (`recurso_tipo` y `recurso_id`); la app no interpreta estados.
///
/// [contexto] es el de la navegación del operador (el del shell); [irAPestana]
/// cambia de pestaña (0 mapa, 1 ofertas, 2 servicios, 3 perfil).
class EnrutadorOperador {
  EnrutadorOperador({required this.contexto, required this.irAPestana});

  final BuildContext Function() contexto;
  final void Function(int pestana) irAPestana;

  /// Abre el destino de la carga de una notificación del sistema.
  Future<void> abrir(DestinoAviso destino) async {
    switch (destino.tipo) {
      case 'solicitud':
        await abrirSolicitudPorId(destino.id);
      case 'ticket':
        await _abrirTicket(destino.id);
      case 'oferta':
        irAPestana(1);
      case 'solicitudes':
        irAPestana(0);
      default:
        break;
    }
  }

  /// Abre el destino de un aviso de la bandeja o de una alerta: la
  /// conversación para los mensajes, la negociación para las ofertas.
  Future<void> abrirAviso(Aviso aviso) async {
    final esSolicitud = aviso.recursoTipo == 'solicitud';
    if (esSolicitud && aviso.canal == CanalAviso.mensajes) {
      await _empujar(ChatPantalla(solicitudId: aviso.recursoId));
    } else if (esSolicitud && aviso.canal == CanalAviso.ofertas) {
      await _empujar(NegociacionPantalla(solicitudId: aviso.recursoId));
    } else {
      await abrir(DestinoAviso(aviso.recursoTipo, aviso.recursoId));
    }
  }

  /// El detalle de una solicitud nueva; si el operador ya negocia, su
  /// negociación (`mi_negociacion` lo dice el servidor).
  Future<void> abrirSolicitudPorId(int id) async {
    final context = contexto();
    if (!context.mounted) return;
    final mercado = context.read<MercadoRepositorio>();
    final mensajes = ScaffoldMessenger.maybeOf(context);
    final texto = AppLocalizations.of(context).alarmaNoSePudoAbrir;
    final SolicitudAbierta solicitud;
    try {
      solicitud = await mercado.detalle(id);
    } on FallaMarketplace {
      mensajes?.showSnackBar(SnackBar(content: Text(texto)));
      return;
    }
    await abrirSolicitud(solicitud);
  }

  Future<void> abrirSolicitud(SolicitudAbierta solicitud) => _empujar(
    solicitud.miNegociacion == MiNegociacion.ninguna
        ? SolicitudDetallePantalla(solicitud: solicitud)
        : NegociacionPantalla(solicitudId: solicitud.id, solicitud: solicitud),
  );

  Future<void> _abrirTicket(int id) {
    final context = contexto();
    if (!context.mounted || context.read<SoporteRepositorio?>() == null) {
      return Future.value();
    }
    return _empujar(TicketDetallePantalla(ticketId: id));
  }

  Future<void> _empujar(Widget pantalla) {
    final context = contexto();
    if (!context.mounted) return Future.value();
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
  }
}
