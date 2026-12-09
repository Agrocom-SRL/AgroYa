import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo, {double ancho = 360}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(
    modo: ModoVisualCampo.claro,
    flavor: Flavor.cliente,
  ),
  home: Scaffold(
    body: Center(
      child: SizedBox(width: ancho, child: hijo),
    ),
  ),
);

void main() {
  const pasos = ['Propiedad', 'Aplicación', 'Cuándo', 'Precio'];

  testWidgets('IndicadorPasosCampo a 360: una línea por rótulo, misma base y '
      'semántica «completado»', (tester) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(const IndicadorPasosCampo(pasos: pasos, actual: 2)),
    );
    for (final p in pasos) {
      expect(
        tester.getRect(find.text(p)).height,
        lessThan(20),
        reason: '$p debe ser de una línea',
      );
    }
    final bases = {
      for (final p in pasos) tester.getRect(find.text(p)).top.roundToDouble(),
    };
    expect(bases.length, 1, reason: 'rótulos en la misma base');
    expect(find.bySemanticsLabel('Propiedad, completado'), findsOneWidget);
    expect(find.bySemanticsLabel('Aplicación, completado'), findsOneWidget);
    expect(find.bySemanticsLabel('Paso 3 de 4: Cuándo'), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('IndicadorPasosCampo con texto ampliado sigue en una línea', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: const IndicadorPasosCampo(pasos: pasos, actual: 3),
        ),
      ),
    );
    final bases = {
      for (final p in pasos) tester.getRect(find.text(p)).top.roundToDouble(),
    };
    expect(bases.length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ArmazonCabeceraPlanaCampo: el separador aparece al desplazar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ArmazonCabeceraPlanaCampo(
          cabecera: const SizedBox(height: 56, child: Text('Titulo')),
          cuerpo: ListView(
            children: [
              for (var i = 0; i < 30; i++)
                SizedBox(height: 40, child: Text('$i')),
            ],
          ),
        ),
        ancho: 400,
      ),
    );
    Color? color() =>
        (tester
                    .widget<AnimatedContainer>(
                      find.byKey(const ValueKey('separador-cabecera-plana')),
                    )
                    .decoration!
                as BoxDecoration)
            .color;
    expect(color()!.a, 0);
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(color()!.a, greaterThan(0));
  });
}
