// «Hectáreas y zonas» del operador: el gráfico de hectáreas por mes usa las
// barras bajas del catálogo (`BarrasMesCampo`, las de «Mis solicitudes»),
// con el valor sobre cada mes y sin la librería de gráficos.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/perfil/presentation/actividad_pantalla.dart';
import 'package:agrocom_field/nucleo/ui/componentes/barras_mes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> montar(WidgetTester tester, List<HectareasMensuales> meses) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          home: ActividadPantalla(meses: meses, zonas: const ['Santa Cruz']),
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
    expect(find.text('Santa Cruz'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin hectáreas no dibuja el gráfico', (tester) async {
    await montar(tester, [
      HectareasMensuales(etiqueta: 'Nov', hectareas: Decimal.zero),
    ]);
    expect(find.byType(BarrasMesCampo), findsNothing);
  });
}
