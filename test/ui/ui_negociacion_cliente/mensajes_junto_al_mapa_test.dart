// Con la fuente real de la app: la de las pruebas es mucho más ancha y los dos
// botones no cabrían en ningún teléfono.
import 'package:agroya/cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  setUpAll(cargarFuentes);

  testWidgets('«Mensajes» va al lado del mapa y se apila si no cabe', (
    tester,
  ) async {
    await montar(
      tester,
      flavor: Flavor.cliente,
      pantalla: const SolicitudDetallePantalla(solicitudId: '4102'),
      dependencias: dependenciasDePrueba(almacenDePrueba()),
    );
    await asentar(tester);
    final mapa = find.byKey(const ValueKey('abrir-en-google-maps'));
    final mensajes = find.byKey(const ValueKey('trabajo-chat'));
    expect(tester.getTopLeft(mensajes).dy, tester.getTopLeft(mapa).dy);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await asentar(tester);
    expect(
      tester.getTopLeft(mensajes).dy,
      greaterThan(tester.getTopLeft(mapa).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
