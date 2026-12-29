// Inicio del operador con la letra del sistema grande: la tarjeta «Mapa no
// disponible» empieza debajo de la cabecera real y nada se encima.

import 'package:agroya/nucleo/marketplace/ui/mapa_no_disponible_campo.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  setUpAll(cargarFuentes);

  for (final tamano in [telefonoChico, telefonoGrande]) {
    for (final escala in [1.3, 1.6, 2.0]) {
      testWidgets('$tamano x$escala: la tarjeta del mapa va bajo la cabecera', (
        tester,
      ) async {
        await montar(
          tester,
          Scaffold(body: MapaSolicitudesPantalla(reloj: relojFijo)),
          dependencias: EntornoNegociacion().dependencias,
          tamano: tamano,
          escala: escala,
          envolverEnScaffold: false,
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        final pastilla = tester.getRect(
          find.byKey(const ValueKey('mercado-disponibilidad')),
        );
        final titulo = find.descendant(
          of: find.byType(MapaNoDisponibleCampo),
          matching: find.text('Mapa no disponible'),
        );
        expect(
          tester.getRect(titulo).top,
          greaterThanOrEqualTo(pastilla.bottom),
        );
        expect(find.byKey(const ValueKey('saludo-hola')), findsOneWidget);
        if (escala == 2.0) {
          await golden(
            tester,
            'mapa_letra_grande_${tamano.width.toInt()}x'
            '${tamano.height.toInt()}_x2',
          );
        }
      });
    }
  }
}
