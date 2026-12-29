// Inicio del operador con la letra del sistema grande: la tarjeta «Mapa no
// disponible» empieza debajo de la cabecera real y nada se encima.

import 'package:agroya/nucleo/marketplace/ui/mapa_no_disponible_campo.dart';
import 'package:agroya/nucleo/ui/componentes/controles_mapa_campo.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  setUpAll(cargarFuentes);

  Future<void> montarMapa(
    WidgetTester tester,
    Size tamano,
    double escala,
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
  }

  testWidgets('360x640 x1: ni la pastilla ni «Ampliar mapa» tapan la tarjeta', (
    tester,
  ) async {
    await montarMapa(tester, telefonoChico, 1);
    final textos = find.descendant(
      of: find.byType(MapaNoDisponibleCampo),
      matching: find.byType(Text),
    );
    for (final clave in ['mercado-disponibilidad', 'mapa-con-hoja-ampliar']) {
      final control = tester.getRect(find.byKey(ValueKey(clave)));
      for (var i = 0; i < textos.evaluate().length; i++) {
        expect(tester.getRect(textos.at(i)).overlaps(control), isFalse);
      }
    }
  });

  testWidgets('412x915 x1.3: el detalle se ve si cabe', (tester) async {
    await montarMapa(tester, telefonoGrande, 1.3);
    expect(find.textContaining('No pudimos mostrar'), findsOneWidget);
  });

  for (final escala in [1.0, 2.0]) {
    testWidgets('360x640 x$escala: avatar, pastilla y campana a 16', (
      tester,
    ) async {
      await montarMapa(tester, telefonoChico, escala);
      final avatar = find.byKey(const ValueKey('mercado-avatar'));
      final pastilla = find.descendant(
        of: find.byKey(const ValueKey('mercado-disponibilidad')),
        matching: find.byType(SuperficieFlotanteCampo),
      );
      expect(tester.getRect(avatar).left, moreOrLessEquals(16, epsilon: 0.5));
      expect(tester.getRect(pastilla).left, moreOrLessEquals(16, epsilon: 0.5));
    });
  }

  for (final tamano in [telefonoChico, telefonoGrande]) {
    for (final escala in [1.3, 1.6, 2.0]) {
      testWidgets('$tamano x$escala: la tarjeta del mapa va bajo la cabecera', (
        tester,
      ) async {
        await montarMapa(tester, tamano, escala);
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
