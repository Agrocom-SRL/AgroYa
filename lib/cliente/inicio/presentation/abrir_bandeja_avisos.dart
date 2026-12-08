import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/cliente/solicitudes/presentation/abrir_solicitud.dart';
import 'package:agroya/cliente/verificacion/presentation/boton_verificar_identidad.dart';
import 'package:agroya/cliente/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/presentation/bandeja_avisos_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/avisos_de_la_cuenta.dart';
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
          alAbrir: (aviso) => _abrirDestino(context, aviso),
        ),
      ),
    ),
  );
}

/// La verificación rechazada abre la verificación de identidad; el ticket
/// respondido, su conversación; una solicitud (o su oferta o mensaje), lo que
/// dice su estado hoy.
void _abrirDestino(BuildContext context, Aviso aviso) {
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
  }
}
