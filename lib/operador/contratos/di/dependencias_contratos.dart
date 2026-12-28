import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/trabajo/avances/avances.dart';
import 'package:agroya/nucleo/trabajo/avances/avances_demo.dart';
import 'package:agroya/nucleo/trabajo/avances/avances_red.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_demo.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_red.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';
import 'package:agroya/operador/calificar_cliente/data/calificar_cliente_demo.dart';
import 'package:agroya/operador/calificar_cliente/data/calificar_cliente_red.dart';
import 'package:agroya/operador/calificar_cliente/domain/calificacion_cliente.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/data/contratos_red.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';

/// Lo que necesitan los contratos del proveedor: leerlos y rescindir o
/// calificar al cliente. Todo en línea, sin `drift` ni outbox (ADR 0016 y
/// 0025). Lo monta el flavor `operador` (ADR 0012).
class DependenciasContratos {
  DependenciasContratos({
    required this.contratos,
    required this.trabajo,
    required this.calificarCliente,
    required this.avances,
  });

  /// Datos ficticios en memoria (`MODO_DEMO`, ADR 0010). Rescindir en la
  /// demo marca el contrato como rescindido, como el servidor.
  factory DependenciasContratos.demo({
    ContratosRepositorio? contratos,
    TrabajoRepositorio? trabajo,
    CalificarClienteRepositorio? calificarCliente,
    AvancesRepositorio? avances,
  }) {
    final lista = contratos ?? ContratosDemo();
    return DependenciasContratos(
      contratos: lista,
      trabajo:
          trabajo ??
          TrabajoDemo(
            parte: ParteTrabajo.proveedor,
            alRescindir: lista is ContratosDemo
                ? (id, _) => lista.marcarRescindido(id)
                : null,
          ),
      calificarCliente: calificarCliente ?? CalificarClienteDemo(),
      avances:
          avances ??
          AvancesDemo.conFotos(
            parte: ParteTrabajo.proveedor,
            // Como el servidor: terminado o rescindido solo se miran.
            enMarcha: (id) async =>
                (await lista.trabajoPorSolicitud(id))?.estado ==
                EstadoContrato.enCurso,
          ),
    );
  }

  /// Contra la API.
  factory DependenciasContratos.red(
    MarketplaceHttp http, {
    UbicacionesRed? ubicaciones,
  }) => DependenciasContratos(
    contratos: ContratosRed(http, ubicaciones),
    trabajo: TrabajoRed(http),
    calificarCliente: CalificarClienteRed(http),
    avances: AvancesRed(http),
  );

  final ContratosRepositorio contratos;

  /// «Rescindir trabajo» con la vista previa de la consecuencia (ADR 0058).
  final TrabajoRepositorio trabajo;

  /// Calificar al cliente (en línea, sin outbox).
  final CalificarClienteRepositorio calificarCliente;

  /// Las fotos del avance del trabajo (ADR 0066).
  final AvancesRepositorio avances;

  List<RepositoryProvider<Object>> get proveedores => [
    RepositoryProvider<DependenciasContratos>.value(value: this),
    RepositoryProvider<ContratosRepositorio>.value(value: contratos),
    RepositoryProvider<TrabajoRepositorio>.value(value: trabajo),
    RepositoryProvider<AvancesRepositorio>.value(value: avances),
    RepositoryProvider<CalificarClienteRepositorio>.value(
      value: calificarCliente,
    ),
  ];

  Widget proveer({required Widget child}) =>
      MultiRepositoryProvider(providers: proveedores, child: child);
}
