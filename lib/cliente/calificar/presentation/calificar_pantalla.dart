import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/calificar/presentation/calificar_pagina.dart';
import '../../../nucleo/notificaciones/presentation/marca_pantalla_abierta.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../domain/fuente_proveedor.dart';
import '../../seguimiento/presentation/seguimiento_pantalla.dart';
import '../domain/calificacion_repositorio.dart';

/// Abre la página para calificar al proveedor de [servicio], la misma que usa
/// el operador para calificar al cliente. Devuelve `true` si la calificación
/// quedó registrada (ahora o antes).
///
/// Con [reemplazar] la página sustituye a la pantalla desde la que se abre
/// (el trabajo terminado), sin apilar dos pantallas; «atrás» vuelve a la
/// anterior. Esa pantalla ya no existe al volver: no se le debe pedir nada.
Future<bool> abrirCalificar(
  BuildContext context,
  Solicitud servicio, {
  bool reemplazar = false,
}) => abrirCalificarPorId(context, servicio.id, reemplazar: reemplazar);

/// Lo mismo que [abrirCalificar] cuando solo se conoce el id del trabajo (el
/// aviso «Calificar» de otra pantalla).
Future<bool> abrirCalificarPorId(
  BuildContext context,
  String solicitudId, {
  bool reemplazar = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final mensajero = ScaffoldMessenger.of(context);
  final repositorio = context.read<CalificacionRepositorio>();
  var registrada = false;
  final navegador = Navigator.of(context);
  final ruta = MaterialPageRoute<void>(
    builder: (contextoPagina) => MarcaPantallaAbierta(
      solicitudId: int.tryParse(solicitudId) ?? 0,
      pantalla: PantallaDeSolicitud.trabajo,
      child: CalificarPagina(
        fuente: FuenteProveedor(repositorio, solicitudId),
        titulo: l10n.seguimientoCalificarOperador,
        alCalificar: () => registrada = true,
        // Si reemplazó al trabajo, la salida a verlo (monto y reclamo) sin
        // que vuelva a saltar la calificación.
        alVerTrabajo: reemplazar
            ? () => Navigator.of(contextoPagina).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => SeguimientoPantalla(
                    solicitudId: solicitudId,
                    calificacionOfrecida: true,
                  ),
                ),
              )
            : null,
      ),
    ),
  );
  await (reemplazar ? navegador.pushReplacement(ruta) : navegador.push(ruta));
  if (registrada) {
    mensajero.showSnackBar(
      SnackBar(content: Text(l10n.calificarGraciasPorCalificarServicio)),
    );
  }
  return registrada;
}
