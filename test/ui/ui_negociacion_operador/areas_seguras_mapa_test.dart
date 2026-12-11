// El saludo del mapa de solicitudes del operador queda bajo la barra de estado
// (inset superior 32). Vive aparte para que las demás pantallas no dependan
// del mapa en el selector de pruebas.

import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_pantalla.dart';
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
}
