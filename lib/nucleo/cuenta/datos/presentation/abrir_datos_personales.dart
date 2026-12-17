import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/datos_personales_repositorio.dart';
import 'datos_personales_pantalla.dart';

/// `recurso_tipo` del aviso que manda el servidor cuando el panel aprueba o
/// rechaza una solicitud de cambio de datos personales (ADR 0088 de
/// `agroya-web`). Lleva a «Mis datos», que muestra cómo quedó.
const recursoSolicitudCambioDatos = 'solicitud_cambio_datos';

/// Abre «Mis datos» (cliente y operador). La pantalla se crea nueva y carga
/// del servidor, así que muestra el estado de la solicitud de hoy y no uno
/// guardado. Si la app no compuso los datos personales, no hace nada.
Future<void> abrirDatosPersonales(BuildContext context) async {
  if (!context.mounted) return;
  final disponible =
      context.read<DatosPersonalesRepositorio?>()?.disponible ?? false;
  if (!disponible) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const DatosPersonalesPantalla()),
  );
}
