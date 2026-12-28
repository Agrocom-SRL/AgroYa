import 'dart:async';

import 'package:flutter/material.dart';

import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/aviso_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// La acción que la cuenta sin aprobar todavía no puede hacer (publicar en el
/// cliente, ofertar en el operador; ADR 0058): el mismo [AvisoEstadoCuenta]
/// de la app, con lo que falta y el camino al Estado de cuenta (ADR 0063). El
/// servidor decide (`puede_publicar`, `puede_ofertar`, `403
/// cuenta_no_aprobada`); la hoja solo lo muestra.
Future<void> mostrarHojaCuentaEnRevision(
  BuildContext context, {
  required EstadoCuenta estado,
  required bool paraOperador,
}) => mostrarHojaInferiorCampo<void>(
  context: context,
  builder: (hoja) => SingleChildScrollView(
    key: const Key('hoja-cuenta-en-revision'),
    padding: const EdgeInsets.all(EspaciadoCampo.m),
    child: AvisoEstadoCuenta(
      estado: estado,
      paraOperador: paraOperador,
      siempreConBoton: true,
      alAbrir: () {
        Navigator.of(hoja).pop();
        unawaited(EstadoCuentaPantalla.abrir(context));
      },
    ),
  ),
);
