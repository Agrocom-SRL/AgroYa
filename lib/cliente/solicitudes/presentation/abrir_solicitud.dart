import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../chat/presentation/chat_pantalla.dart';
import '../../ofertas/presentation/ofertas_pantalla.dart';
import '../../seguimiento/presentation/seguimiento_pantalla.dart';
import '../domain/destino_cliente.dart';
import '../domain/solicitudes_repositorio.dart';
import 'solicitud_detalle_pantalla.dart';

/// La pantalla del cliente para una solicitud según su estado.
Widget pantallaDeSolicitudPorDestino(PantallaDestino destino, String id) =>
    switch (destino) {
      PantallaDestino.comparador => OfertasPantalla(solicitudId: id),
      PantallaDestino.seguimiento => SeguimientoPantalla(solicitudId: id),
      PantallaDestino.detalle => SolicitudDetallePantalla(solicitudId: id),
    };

/// Abre lo que corresponde a una solicitud por su estado, no por el tipo de
/// aviso que llevó hasta ella. [estado] es el que trae el aviso, si lo trae;
/// si no, se lee la solicitud del servidor. Un mensaje nuevo abre el chat.
/// Sin dato (sin red o no existe) abre el detalle, que explica qué pasó.
Future<void> abrirSolicitudPorEstado(
  BuildContext context,
  int id, {
  String? estado,
  bool mensaje = false,
}) async {
  final navegador = Navigator.of(context);
  final texto = '$id';
  Widget pantalla;
  if (mensaje) {
    pantalla = ChatConOperadorPantalla(solicitudId: texto);
  } else {
    PantallaDestino destino;
    if (estado != null) {
      destino = pantallaPorEstado(estado);
    } else {
      try {
        final s = await context.read<SolicitudesRepositorio>().porId(texto);
        destino = s == null ? PantallaDestino.detalle : pantallaDeSolicitud(s);
      } on Object {
        destino = PantallaDestino.detalle;
      }
    }
    pantalla = pantallaDeSolicitudPorDestino(destino, texto);
  }
  if (!navegador.mounted) return;
  await navegador.push(MaterialPageRoute<void>(builder: (_) => pantalla));
}
