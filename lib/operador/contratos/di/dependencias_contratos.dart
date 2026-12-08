import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_demo.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_red.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';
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
    required this.trabajo,
  });

  /// Datos ficticios en memoria (`MODO_DEMO`, ADR 0010). Rescindir en la
  /// demo marca el contrato como rescindido, como el servidor.
  factory DependenciasContratos.demo({
    ContratosRepositorio? contratos,
    AccionesContratoRepositorio? acciones,
    TrabajoRepositorio? trabajo,
  }) {
    final lista = contratos ?? ContratosDemo();
    return DependenciasContratos(
      contratos: lista,
      acciones: acciones ?? AccionesContratoDemo(),
      trabajo:
          trabajo ??
          TrabajoDemo(
            parte: ParteTrabajo.proveedor,
            alRescindir: lista is ContratosDemo
                ? (id, _) => lista.marcarRescindido(id)
                : null,
          ),
    );
  }

  /// Contra la API.
  factory DependenciasContratos.red(
    MarketplaceHttp http, {
    UbicacionesRed? ubicaciones,
  }) => DependenciasContratos(
    contratos: ContratosRed(http, ubicaciones),
    acciones: AccionesContratoRed(http),
    trabajo: TrabajoRed(http),
  );

  final ContratosRepositorio contratos;

  /// Rescindir el contrato y calificar al cliente (en línea, sin outbox).
  final AccionesContratoRepositorio acciones;

  /// «Rescindir trabajo» con la vista previa de la consecuencia (ADR 0058).
  final TrabajoRepositorio trabajo;

  List<RepositoryProvider<Object>> get proveedores => [
    RepositoryProvider<DependenciasContratos>.value(value: this),
    RepositoryProvider<ContratosRepositorio>.value(value: contratos),
    RepositoryProvider<AccionesContratoRepositorio>.value(value: acciones),
    RepositoryProvider<TrabajoRepositorio>.value(value: trabajo),
  ];

  Widget proveer({required Widget child}) =>
      MultiRepositoryProvider(providers: proveedores, child: child);
}
