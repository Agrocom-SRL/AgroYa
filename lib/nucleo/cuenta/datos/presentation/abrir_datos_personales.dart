import 'package:flutter/material.dart';

import 'editar_datos_pantalla.dart';

/// `recurso_tipo` del aviso que manda el servidor cuando el panel aprueba o
/// rechaza una solicitud de cambio de datos personales (ADR 0093 de
/// `agroya-web`).
const recursoSolicitudCambioDatos = 'solicitud_cambio_datos';

/// Abre el bloque del nombre, que carga del servidor y muestra cómo quedó la
/// solicitud (pendiente o rechazada con su motivo). Si la app no compuso los
/// datos personales, no hace nada.
Future<void> abrirDatosPersonales(BuildContext context) async {
  if (!context.mounted) return;
  await abrirEditarDatos(context);
}
