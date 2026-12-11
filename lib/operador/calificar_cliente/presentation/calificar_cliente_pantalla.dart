import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/calificar/domain/calificacion.dart';
import 'package:agroya/nucleo/calificar/presentation/calificar_pagina.dart';
import 'package:agroya/nucleo/notificaciones/presentation/marca_pantalla_abierta.dart';
import 'package:agroya/operador/calificar_cliente/domain/calificacion_cliente.dart';

/// Calificar al cliente de un trabajo: la página compartida con la app del
/// cliente, ligada al repositorio del operador.
class CalificarClientePantalla extends StatelessWidget {
  const CalificarClientePantalla({
    required this.solicitudId,
    this.alCalificar,
    this.alVerTrabajo,
    super.key,
  });

  final int solicitudId;
  final VoidCallback? alCalificar;
  final VoidCallback? alVerTrabajo;

  @override
  Widget build(BuildContext context) => MarcaPantallaAbierta(
    solicitudId: solicitudId,
    pantalla: PantallaDeSolicitud.trabajo,
    child: CalificarPagina(
      fuente: _FuenteCliente(
        context.read<CalificarClienteRepositorio>(),
        solicitudId,
      ),
      titulo: AppLocalizations.of(context).contratoCalificarCliente,
      alCalificar: alCalificar,
      alVerTrabajo: alVerTrabajo,
    ),
  );
}

class _FuenteCliente implements FuenteCalificar {
  _FuenteCliente(this._repositorio, this._solicitudId);

  final CalificarClienteRepositorio _repositorio;
  final int _solicitudId;

  @override
  Future<EstadoCalificacion> estado() => _repositorio.estado(_solicitudId);

  @override
  Future<CalificacionDada> calificar({
    required int estrellas,
    Set<String> etiquetas = const {},
    String? comentario,
  }) => _repositorio.calificar(
    _solicitudId,
    estrellas: estrellas,
    etiquetas: etiquetas,
    comentario: comentario,
  );
}
