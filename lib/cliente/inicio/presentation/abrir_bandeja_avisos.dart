import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/cliente/solicitudes/presentation/abrir_solicitud.dart';
import 'package:agroya/cliente/verificacion/presentation/boton_verificar_identidad.dart';
import 'package:agroya/cliente/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/abrir_datos_personales.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/presentation/bandeja_avisos_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/avisos_de_la_cuenta.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/presentation/bandeja_cubit.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/soporte/presentation/ticket_detalle_pantalla.dart';

/// Abre «Mis notificaciones», la pantalla compartida con el operador; el
/// cliente solo pone a dónde lleva cada aviso.
Future<void> abrirBandejaDeAvisos(BuildContext context) {
  final avisos = context.read<AvisosDeLaCuenta>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider(
        create: (_) => BandejaCubit(avisos.bandeja)..cargar(),
        child: BandejaAvisosPantalla(
          alAbrir: (aviso) => abrirDestinoDeAviso(context, aviso),
        ),
      ),
    ),
  );
}

/// La verificación rechazada abre la verificación de identidad; el ticket
/// respondido, su conversación; una solicitud (o su oferta o mensaje), lo que
/// dice su estado hoy; la solicitud de cambio de datos resuelta, «Mis datos».
/// Un recurso desconocido no abre nada.
void abrirDestinoDeAviso(BuildContext context, Aviso aviso) {
  switch (aviso.recursoTipo) {
    case 'documento':
      if (BotonVerificarIdentidad.disponible(context)) {
        abrirVerificacion(context);
      }
    case 'solicitud' || 'oferta':
      unawaited(
        abrirSolicitudPorEstado(
          context,
          aviso.recursoId,
          estado: aviso.estado,
          mensaje: aviso.tipo == 'mensaje_nuevo',
        ),
      );
    case 'ticket':
      if (context.read<SoporteRepositorio?>() == null) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TicketDetallePantalla(ticketId: aviso.recursoId),
        ),
      );
    case recursoSolicitudCambioDatos:
      unawaited(abrirDatosPersonales(context));
  }
}

/// Abre lo que dice la notificación del sistema tocada: la solicitud según su
/// estado (también para sus ofertas y mensajes), el ticket de soporte o, si el
/// panel resolvió una solicitud de cambio de datos, «Mis datos». Un recurso
/// desconocido no abre nada.
void abrirDestinoDeNotificacion(BuildContext context, DestinoAviso destino) {
  switch (destino.tipo) {
    case 'solicitud' || 'oferta':
      // Por el estado que tiene hoy la solicitud, no por el aviso.
      unawaited(
        abrirSolicitudPorEstado(
          context,
          destino.id,
          estado: destino.estado,
          mensaje: destino.esMensaje,
        ),
      );
    case 'ticket':
      if (context.read<SoporteRepositorio?>() == null) return;
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TicketDetallePantalla(ticketId: destino.id),
          ),
        ),
      );
    case recursoSolicitudCambioDatos:
      unawaited(abrirDatosPersonales(context));
  }
}
