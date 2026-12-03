// ChipCompactoCampo: filtro chico a la vista con el área táctil del flavor.

import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget hijo, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Flavor flavor = Flavor.operador,
}) => MaterialApp(
  theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
  home: Scaffold(body: Center(child: hijo)),
);

Finder _pildora() => find.descendant(
  of: find.byType(ChipCompactoCampo),
  matching: find.byType(AnimatedContainer),
);

void main() {
  testWidgets('en el operador lo visible es chico y el área táctil mide 56', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ChipCompactoCampo(
          etiqueta: 'Valles',
          seleccionado: false,
          alTocar: () {},
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(ChipCompactoCampo)).height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.guantes),
    );
    expect(tester.getSize(_pildora()).height, lessThan(48));
  });

  testWidgets('en el oscuro de campo el área táctil mide 72', (tester) async {
    await tester.pumpWidget(
      _app(
        ChipCompactoCampo(
          etiqueta: 'Valles',
          seleccionado: false,
          alTocar: () {},
        ),
        modo: ModoVisualCampo.oscuro,
      ),
    );
    expect(
      tester.getSize(find.byType(ChipCompactoCampo)).height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.campo),
    );
  });

  testWidgets('en el cliente el área táctil mide 48', (tester) async {
    await tester.pumpWidget(
      _app(
        ChipCompactoCampo(
          etiqueta: 'Valles',
          seleccionado: false,
          alTocar: () {},
        ),
        flavor: Flavor.cliente,
      ),
    );
    expect(
      tester.getSize(find.byType(ChipCompactoCampo)).height,
      ObjetivoTactilCampo.minimo,
    );
  });

  testWidgets('el toque fuera de la píldora, dentro del área, también elige', (
    tester,
  ) async {
    var toques = 0;
    await tester.pumpWidget(
      _app(
        ChipCompactoCampo(
          etiqueta: 'Valles',
          seleccionado: false,
          alTocar: () => toques++,
        ),
      ),
    );
    final area = tester.getRect(find.byType(ChipCompactoCampo));
    final pildora = tester.getRect(_pildora());
    // Justo arriba de la píldora, todavía dentro del área táctil.
    await tester.tapAt(Offset(area.center.dx, (area.top + pildora.top) / 2));
    await tester.tap(find.text('Valles'));
    expect(toques, 2);
  });

  testWidgets('elegido lleva check y se anuncia seleccionado con su cifra', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ChipCompactoCampo(
          etiqueta: 'Mensajes',
          seleccionado: true,
          contador: 3,
          etiquetaContador: '3 sin leer',
          alTocar: () {},
        ),
      ),
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    final contador = tester.widget<ContadorCampo>(find.byType(ContadorCampo));
    expect(contador.tono, TonoContador.aviso);
    expect(
      tester.getSemantics(find.byType(ChipCompactoCampo)),
      matchesSemantics(
        label: 'Mensajes, 3 sin leer',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
  });
}
