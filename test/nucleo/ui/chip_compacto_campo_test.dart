// ChipCompactoCampo: filtro chico a la vista con el área táctil del flavor.

import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// La cápsula visible de la variante filtro.
Finder _capsula() => find.descendant(
  of: find.byType(ChipCompactoCampo),
  matching: find.byType(DecoratedBox),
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

  group('ChipCompactoCampo.filtro', () {
    late List<MethodCall> llamadas;

    setUp(() {
      llamadas = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (llamada) async {
            llamadas.add(llamada);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    Widget filtro({bool seleccionado = false, VoidCallback? alTocar}) =>
        ChipCompactoCampo.filtro(
          etiqueta: 'Urgente',
          seleccionado: seleccionado,
          alTocar: alTocar ?? () {},
        );

    testWidgets('en el operador la cápsula mide 32 y el área táctil 56', (
      tester,
    ) async {
      await tester.pumpWidget(_app(filtro()));
      expect(
        tester.getSize(find.byType(ChipCompactoCampo)).height,
        greaterThanOrEqualTo(ObjetivoTactilCampo.guantes),
      );
      expect(
        tester.getSize(_capsula()).height,
        ChipCompactoCampo.altoVisibleFiltro,
      );
    });

    testWidgets('en el oscuro de campo el área táctil mide 72', (tester) async {
      await tester.pumpWidget(_app(filtro(), modo: ModoVisualCampo.oscuro));
      expect(
        tester.getSize(find.byType(ChipCompactoCampo)).height,
        greaterThanOrEqualTo(ObjetivoTactilCampo.campo),
      );
    });

    testWidgets('se anuncia como botón con su estado de selección', (
      tester,
    ) async {
      await tester.pumpWidget(_app(filtro(seleccionado: true)));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(ChipCompactoCampo)),
        matchesSemantics(
          label: 'Urgente',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      await tester.pumpWidget(_app(filtro()));
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(
        tester.getSemantics(find.byType(ChipCompactoCampo)),
        matchesSemantics(
          label: 'Urgente',
          isButton: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets(
      'el toque fuera de la cápsula, dentro del área, también elige',
      (tester) async {
        var toques = 0;
        await tester.pumpWidget(_app(filtro(alTocar: () => toques++)));
        final area = tester.getRect(find.byType(ChipCompactoCampo));
        final capsula = tester.getRect(_capsula());
        expect(capsula.top, greaterThan(area.top));
        await tester.tapAt(
          Offset(area.center.dx, (area.top + capsula.top) / 2),
        );
        await tester.tapAt(
          Offset(area.center.dx, (capsula.bottom + area.bottom) / 2),
        );
        expect(toques, 2);
      },
    );

    testWidgets('al tocarlo da la háptica de selección', (tester) async {
      await tester.pumpWidget(_app(filtro()));
      await tester.tap(find.text('Urgente'));
      expect(
        llamadas.where(
          (c) =>
              c.method == 'HapticFeedback.vibrate' &&
              c.arguments == 'HapticFeedbackType.selectionClick',
        ),
        hasLength(1),
      );
    });

    testWidgets('sin alTocar queda deshabilitado y no vibra', (tester) async {
      await tester.pumpWidget(
        _app(
          const ChipCompactoCampo.filtro(
            etiqueta: 'Urgente',
            seleccionado: false,
            alTocar: null,
          ),
        ),
      );
      await tester.tap(find.text('Urgente'), warnIfMissed: false);
      expect(
        tester.getSemantics(find.byType(ChipCompactoCampo)),
        containsSemantics(
          label: 'Urgente',
          isButton: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      expect(
        llamadas.where((c) => c.method == 'HapticFeedback.vibrate'),
        isEmpty,
      );
    });
  });
}
