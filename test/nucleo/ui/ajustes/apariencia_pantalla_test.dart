// Apariencia: cada vista previa enseña el 60/30/10 completo, con el ámbar
// en el contador de avisos y en la acción principal, y la leyenda lo dice.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/ajustes/apariencia_pantalla.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_visual/tema_visual_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _abrir(WidgetTester tester, {double escala = 1}) async {
  final cubit = TemaVisualCubit(AlmacenTemaVisualMemoria());
  addTearDown(cubit.close);
  tester.view.physicalSize = const Size(360, 640) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const AparienciaPantalla(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Color? _color(WidgetTester tester, Key clave) {
  final decoracion = tester
      .widget<Container>(
        find
            .descendant(
              of: find.byKey(clave),
              matching: find.byType(Container),
              matchRoot: true,
            )
            .first,
      )
      .decoration;
  return (decoracion! as BoxDecoration).color;
}

void main() {
  testWidgets('el ámbar está en el contador y en la acción de cada tema', (
    tester,
  ) async {
    await _abrir(tester);
    for (final modo in ModoVisualCampo.values) {
      final p = PaletaCampo.deModo(modo, flavor: Flavor.cliente);
      expect(
        _color(tester, Key('apariencia-contador-${modo.name}')),
        p.ambar,
        reason: modo.name,
      );
      expect(
        _color(tester, Key('apariencia-accion-${modo.name}')),
        p.ambar,
        reason: modo.name,
      );
    }
  });

  testWidgets('la barra 60/30/10 se ve y la leyenda se lee de una vez', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await _abrir(tester);
    expect(find.text('Neutros 60 %'), findsOneWidget);
    expect(find.text('Verde 30 %'), findsOneWidget);
    expect(find.text('Ámbar 10 %'), findsOneWidget);
    // Las tres franjas miden en proporción 6:3:1 y tienen alto.
    final franjas = tester
        .widgetList<Expanded>(
          find.descendant(
            of: find.byKey(const Key('apariencia-proporcion')),
            matching: find.byType(Expanded),
          ),
        )
        .toList();
    expect([for (final f in franjas) f.flex], [6, 3, 1]);
    final cajas = find.descendant(
      of: find.byKey(const Key('apariencia-proporcion')),
      matching: find.byType(ColoredBox),
    );
    for (final e in cajas.evaluate()) {
      expect((e.renderObject! as RenderBox).size.height, greaterThan(0));
    }
    expect(
      find.bySemanticsLabel(RegExp('60 % de neutros, 30 % de verde y 10 %')),
      findsOneWidget,
    );
    semantica.dispose();
  });

  testWidgets('«Tema» es más grande que el nombre de cada opción', (
    tester,
  ) async {
    await _abrir(tester);
    final tema = tester.widget<Text>(find.text('Tema')).style!.fontSize!;
    final claro = tester.widget<Text>(find.text('Claro')).style!.fontSize!;
    final leyenda = tester
        .widget<Text>(find.text('Verde 30 %'))
        .style!
        .fontSize!;
    expect(tema, greaterThan(claro));
    expect(claro, greaterThan(leyenda));
  });

  testWidgets('al 200 % no desborda', (tester) async {
    await _abrir(tester, escala: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Ámbar 10 %'), findsOneWidget);
  });
}
