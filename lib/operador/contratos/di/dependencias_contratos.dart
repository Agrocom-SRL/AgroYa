import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';
import 'package:agroya/operador/calificar_cliente/data/calificar_cliente_demo.dart';
import 'package:agroya/operador/calificar_cliente/data/calificar_cliente_red.dart';
import 'package:agroya/operador/calificar_cliente/domain/calificacion_cliente.dart';
import 'package:agroya/operador/contratos/data/acciones_contrato_demo.dart';
import 'package:agroya/operador/contratos/data/acciones_contrato_red.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/data/contratos_red.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';

/// Lo que necesitan los contratos del proveedor: leerlos y rescindir o
/// calificar al cliente. Todo en línea, sin `drift` ni outbox (ADR 0016 y
/// 0025). Lo monta el flavor `operador` (ADR 0012).
class DependenciasContratos {
  DependenciasContratos({
    required this.contratos,
    required this.acciones,
    required this.calificarCliente,
  });

  /// Datos ficticios en memoria (`MODO_DEMO`, ADR 0010). Rescindir en la
  /// demo marca el contrato como rescindido, como el servidor.
  factory DependenciasContratos.demo({
    ContratosRepositorio? contratos,
    AccionesContratoRepositorio? acciones,
    CalificarClienteRepositorio? calificarCliente,
  }) {
    final lista = contratos ?? ContratosDemo();
    return DependenciasContratos(
      contratos: lista,
      acciones:
          acciones ??
          AccionesContratoDemo(
            alRescindir: lista is ContratosDemo ? lista.marcarRescindido : null,
          ),
      calificarCliente: calificarCliente ?? CalificarClienteDemo(),
    );
  }

  /// Contra la API.
  factory DependenciasContratos.red(
    MarketplaceHttp http, {
    UbicacionesRed? ubicaciones,
  }) => DependenciasContratos(
    contratos: ContratosRed(http, ubicaciones),
    acciones: AccionesContratoRed(http),
    calificarCliente: CalificarClienteRed(http),
  );

  final ContratosRepositorio contratos;

  /// Rescindir el contrato (en línea, sin outbox).
  final AccionesContratoRepositorio acciones;

  /// Calificar al cliente (en línea, sin outbox).
  final CalificarClienteRepositorio calificarCliente;

  List<RepositoryProvider<Object>> get proveedores => [
    RepositoryProvider<DependenciasContratos>.value(value: this),
    RepositoryProvider<ContratosRepositorio>.value(value: contratos),
    RepositoryProvider<AccionesContratoRepositorio>.value(value: acciones),
    RepositoryProvider<CalificarClienteRepositorio>.value(
      value: calificarCliente,
    ),
  ];

  Widget proveer({required Widget child}) =>
      MultiRepositoryProvider(providers: proveedores, child: child);
}
