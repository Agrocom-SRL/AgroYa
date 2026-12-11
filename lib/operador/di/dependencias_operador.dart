import 'package:flutter/widgets.dart';

import '../../nucleo/conectividad/data/conectividad_falsa.dart';
import '../../nucleo/conectividad/domain/conectividad_servicio.dart';

import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';

/// Repositorios del flavor operador: los del proveedor (mapa de solicitudes,
/// ofertas, contratos, drones y perfil). La implementación demo (`MODO_DEMO`,
/// ADR 0010) y la real se eligen aquí.
class DependenciasOperador {
  DependenciasOperador({
    required this.proveedor,
    ConectividadServicio? conectividad,
  }) : conectividad = conectividad ?? ConectividadFalsa();

  /// [usuarioDemo] `demo.espera` entra con la cuenta en espera (ADR 0041).
  /// [almacen] permite fijar los datos (y su reloj) desde una prueba.
  factory DependenciasOperador.demo({
    AlmacenDemoProveedor? almacen,
    DependenciasProveedor? proveedor,
    ConectividadServicio? conectividad,
    String? usuarioDemo,
  }) => DependenciasOperador(
    proveedor:
        proveedor ??
        DependenciasProveedor.demo(
          almacen ?? AlmacenDemoProveedor(),
          usuarioDemo: usuarioDemo,
        ),
    conectividad: conectividad,
  );

  final DependenciasProveedor proveedor;

  /// Falsa por defecto (demo y pruebas); la real solo la monta `main_operador`.
  final ConectividadServicio conectividad;

  Widget proveer({required Widget child}) => proveedor.proveer(child: child);
}
