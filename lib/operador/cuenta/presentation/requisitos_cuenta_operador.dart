import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/contenido_estado_cuenta.dart';
import 'package:agroya/nucleo/soporte/presentation/ayuda_soporte_pantalla.dart';
import 'package:agroya/nucleo/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/dron/presentation/abrir_dron.dart';
import 'package:agroya/operador/dron/presentation/dron_formulario_pantalla.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';

/// Lo que el operador aporta al estado de la cuenta (ADR 0060, fase 2): cada
/// foto de identidad abre la verificación compartida con el cliente (fase 3); sin
/// dron, el formulario del dron. Cada dron abre su ficha con sus fotos; «Mis
/// drones» si el servidor pide fotos y no se pudo leer cuál. Tras un
/// rechazo, se reenvía a revisión con `POST /api/proveedores/mi/reenviar`.
final contenidoEstadoCuentaOperador = ContenidoEstadoCuenta(
  abrirRequisito: _abrir,
  abrirDron: abrirDron,
  reenviarARevision: (context) =>
      context.read<CuentaProveedorRepositorio>().reenviarARevision(),
);

Future<void> _abrir(BuildContext context, String requisito) async {
  final tipo = TipoDocumentoProveedor.deCodigo(requisito);
  if (tipo != null) return abrirVerificacion(context);
  final Widget? pantalla = switch (requisito) {
    RequisitoCuenta.registrarDron => const DronFormularioPantalla(),
    RequisitoCuenta.subirFotosDron ||
    RequisitoCuenta.misDrones => const DronesPantalla(),
    RequisitoCuenta.soporte => const AyudaSoportePantalla(),
    _ => null,
  };
  if (pantalla == null) return;
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
}
