// «Hectáreas» del operador: el gráfico de hectáreas por mes usa las
// barras bajas del catálogo (`BarrasMesCampo`, las de «Mis solicitudes»),
// con el valor sobre cada mes y sin la librería de gráficos.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/perfil/presentation/actividad_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/barras_mes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> montar(
    WidgetTester tester,
    List<HectareasMensuales> meses, {
    VoidCallback? alVerSolicitudes,
  }) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
      home: ActividadPantalla(meses: meses, alVerSolicitudes: alVerSolicitudes),
    ),
  );

  testWidgets('el gráfico escribe las hectáreas de cada mes con datos', (
    tester,
  ) async {
    await montar(tester, [
      HectareasMensuales(etiqueta: 'Oct', hectareas: Decimal.parse('85.5')),
      HectareasMensuales(etiqueta: 'Nov', hectareas: Decimal.parse('120')),
    ]);
    expect(find.byType(BarrasMesCampo), findsOneWidget);
    expect(find.text('85,5'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin hectáreas no dibuja el gráfico', (tester) async {
    await montar(tester, [
      HectareasMensuales(etiqueta: 'Nov', hectareas: Decimal.zero),
    ]);
    expect(find.byType(BarrasMesCampo), findsNothing);
    expect(find.byKey(const Key('hectareas-vacio')), findsOneWidget);
    expect(find.text('Ver solicitudes'), findsNothing);
  });

  testWidgets('sin hectáreas, el botón lleva a las solicitudes', (
    tester,
  ) async {
    var toques = 0;
    await montar(tester, const [], alVerSolicitudes: () => toques++);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver solicitudes'));
    await tester.tap(find.text('Ver solicitudes'));
    expect(toques, 1);
    expect(tester.takeException(), isNull);
  });
}
