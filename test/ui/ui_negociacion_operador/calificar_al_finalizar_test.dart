// Cuando el trabajo que el operador tiene abierto pasa a finalizado y el
// servidor deja calificar al cliente, la calificación reemplaza al trabajo, una
// sola vez; si no puede calificar, solo actualiza la pantalla.

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/operador/calificar_cliente/presentation/calificar_cliente_pantalla.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

class _TrabajoQueTermina extends ContratosDemo {
  _TrabajoQueTermina({required this.puedeCalificar}) : super(reloj: relojFijo);

  final bool puedeCalificar;
  bool terminado = false;

  @override
  Future<Contrato?> trabajoPorSolicitud(int solicitudId) async {
    if (!terminado) return super.trabajoPorSolicitud(solicitudId);
    return Contrato(
      id: solicitudId,
      estado: EstadoContrato.finalizado,
      hectareas: Decimal.parse('10'),
      puedeCalificarCliente: puedeCalificar,
    );
  }
}

void main() {
  setUpAll(cargarFuentes);

  late BusDeCambios bus;
  setUp(() => bus = BusDeCambios());
  tearDown(() => bus.cerrar());

  Future<_TrabajoQueTermina> abrir(
    WidgetTester tester, {
    required bool puedeCalificar,
  }) async {
    final repo = _TrabajoQueTermina(puedeCalificar: puedeCalificar);
    final entorno = EntornoNegociacion(contratos: repo);
    final enCurso = (await repo.listar()).firstWhere((c) => c.id == 10);
    await montar(
      tester,
      ContratoPantalla(contrato: enCurso),
      dependencias: entorno.dependencias,
      envolverEnScaffold: false,
      envoltorios: [
        (w) => RepositoryProvider<BusDeCambios>.value(value: bus, child: w),
      ],
    );
    return repo;
  }

  Future<void> cambio(
    WidgetTester tester, {
    FuenteDeCambio fuente = FuenteDeCambio.consulta,
  }) async {
    bus.publicarCambio(10, fuente: fuente);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('mirando el trabajo que pasa a finalizado: la calificación lo '
      'reemplaza, una sola vez aunque el cambio llegue por socket y por push', (
    tester,
  ) async {
    final repo = await abrir(tester, puedeCalificar: true);
    expect(find.byType(CalificarClientePantalla), findsNothing);

    repo.terminado = true;
    await cambio(tester, fuente: FuenteDeCambio.socket);
    await cambio(tester, fuente: FuenteDeCambio.push);
    expect(find.byType(CalificarClientePantalla), findsOneWidget);
    // No se apilan: el trabajo ya no está debajo.
    expect(find.byType(ContratoPantalla, skipOffstage: false), findsNothing);

    await cambio(tester);
    expect(find.byType(CalificarClientePantalla), findsOneWidget);
  });

  testWidgets('pasa a finalizado sin poder calificar: solo se actualiza', (
    tester,
  ) async {
    final repo = await abrir(tester, puedeCalificar: false);
    repo.terminado = true;
    await cambio(tester);
    expect(find.byType(CalificarClientePantalla), findsNothing);
    expect(find.text('Trabajo finalizado'), findsOneWidget);
  });

  testWidgets('sin calificar, «Ver el trabajo» lleva al trabajo terminado con '
      'el reclamo y no vuelve a abrir la calificación', (tester) async {
    final repo = await abrir(tester, puedeCalificar: true);
    repo.terminado = true;
    await cambio(tester);
    expect(find.byType(CalificarClientePantalla), findsOneWidget);

    await tester.tap(find.byKey(const Key('calificar-ver-trabajo')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CalificarClientePantalla), findsNothing);
    expect(find.byType(ContratoPantalla), findsOneWidget);
    expect(find.text('Trabajo finalizado'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('reclamo-entrada')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('reclamo-entrada')), findsOneWidget);
  });
}
