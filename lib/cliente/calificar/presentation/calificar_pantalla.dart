import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/calificar/presentation/calificar_pagina.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../domain/fuente_proveedor.dart';
import '../domain/calificacion_repositorio.dart';

/// Abre la página para calificar al proveedor de [servicio], la misma que usa
/// el operador para calificar al cliente. Devuelve `true` si la calificación
/// quedó registrada (ahora o antes).
Future<bool> abrirCalificar(BuildContext context, Solicitud servicio) async {
  final l10n = AppLocalizations.of(context);
  final mensajero = ScaffoldMessenger.of(context);
  final repositorio = context.read<CalificacionRepositorio>();
  var registrada = false;
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => CalificarPagina(
        fuente: FuenteProveedor(repositorio, servicio.id),
        titulo: l10n.seguimientoCalificarOperador,
        alCalificar: () => registrada = true,
      ),
    ),
  );
  if (registrada) {
    mensajero.showSnackBar(
      SnackBar(content: Text(l10n.calificarGraciasPorCalificarServicio)),
    );
  }
  return registrada;
}
