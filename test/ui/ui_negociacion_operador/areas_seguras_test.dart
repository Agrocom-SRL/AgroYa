// Las barras del sistema de Android (inset superior 32, inferior 48) no tapan
// las pantallas del operador: el control de arriba queda bajo la barra de
// estado y el último elemento sobre la de navegación.

import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/estado_ya_no_disponible.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_detalle_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  setUpAll(cargarFuentes);

  const superior = 32.0;
  const inferior = 48.0;
  late EntornoNegociacion entorno;
  setUp(() {
    entorno = EntornoNegociacion();
  });

  /// Los insets del sistema son físicos: se escalan para valer 32 y 48 dp.
  void conInsets(WidgetTester tester) {
    final k = tester.view.devicePixelRatio;
    final relleno = FakeViewPadding(top: superior * k, bottom: inferior * k);
    tester.view.padding = relleno;
    tester.view.viewPadding = relleno;
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
  }

  Future<void> esperar(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  double altoVista(WidgetTester tester) =>
      tester.view.physicalSize.height / tester.view.devicePixelRatio;

  testWidgets('mapa de solicitudes: el saludo queda bajo la barra de estado', (
    tester,
  ) async {
    await montar(
      tester,
      MapaSolicitudesPantalla(reloj: relojFijo),
      dependencias: entorno.dependencias,
      envolverEnScaffold: false,
      envoltorios: [(h) => Scaffold(body: h)],
    );
    conInsets(tester);
    await esperar(tester);
    final arriba = tester.getTopLeft(
      find.byKey(const ValueKey('mercado-avatar')),
    );
    expect(arriba.dy, greaterThanOrEqualTo(superior));
  });

  testWidgets('detalle de solicitud: el botón de ofertar queda sobre la barra '
      'de navegación y volver bajo la de estado', (tester) async {
    final solicitud = entorno.almacenNegociacion.solicitudes.firstWhere(
      (s) => s.id == 1,
    );
    await montar(
      tester,
      SolicitudDetallePantalla(solicitud: solicitud, reloj: relojFijo),
      dependencias: entorno.dependencias,
      envolverEnScaffold: false,
    );
    conInsets(tester);
    await esperar(tester);
    final ofertar = tester.getBottomLeft(
      find.byKey(const ValueKey('detalle-ofertar')),
    );
    expect(ofertar.dy, lessThanOrEqualTo(altoVista(tester) - inferior));
    final volver = tester.getTopLeft(
      find.byKey(const ValueKey('detalle-volver')),
    );
    expect(volver.dy, greaterThanOrEqualTo(superior));
  });

  testWidgets('trabajo: lo último de la lista sube sobre la barra de '
      'navegación al desplazar', (tester) async {
    final elegido = (await entorno.contratosDemo.listar()).firstWhere(
      (c) => c.id == 10,
    );
    await montar(
      tester,
      ContratoPantalla(contrato: elegido),
      dependencias: entorno.dependencias,
      envolverEnScaffold: false,
    );
    conInsets(tester);
    await esperar(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -5000));
    await tester.pumpAndSettle();
    final lista = tester.getBottomLeft(find.byType(ListView).first).dy;
    final textos = find.descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Text),
    );
    var ultimo = 0.0;
    for (final e in textos.evaluate()) {
      final y = tester.getBottomLeft(find.byWidget(e.widget)).dy;
      if (y <= lista && y > ultimo) ultimo = y;
    }
    expect(ultimo, lessThanOrEqualTo(altoVista(tester) - inferior));
  });

  testWidgets('solicitud ya no disponible: la salida queda sobre la barra', (
    tester,
  ) async {
    await montar(
      tester,
      const EstadoYaNoDisponible(),
      dependencias: entorno.dependencias,
      envolverEnScaffold: false,
      envoltorios: [(h) => Scaffold(body: h)],
    );
    conInsets(tester);
    await tester.pumpAndSettle();
    final salida = tester.getBottomLeft(find.text('Volver').last);
    expect(salida.dy, lessThanOrEqualTo(altoVista(tester) - inferior));
  });
}
