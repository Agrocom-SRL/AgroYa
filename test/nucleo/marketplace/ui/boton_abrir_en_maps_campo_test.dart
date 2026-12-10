// «Abrir en Google Maps»: arma la dirección de búsqueda con el punto y avisa
// si no se pudo abrir.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_abrir_en_maps_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _montar(WidgetTester tester, AbridorDeMapa abridor) =>
    tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(),
        home: Scaffold(
          body: BotonAbrirEnMapsCampo(
            punto: const GeoPunto(-17.78, -63.18),
            abridor: abridor,
          ),
        ),
      ),
    );

void main() {
  testWidgets('abre la búsqueda de Google Maps con latitud y longitud', (
    tester,
  ) async {
    Uri? abierta;
    await _montar(tester, (url) async {
      abierta = url;
      return true;
    });
    expect(find.text('Abrir en Google Maps'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('abrir-en-google-maps')));
    await tester.pump();
    expect(
      abierta.toString(),
      'https://www.google.com/maps/search/?api=1&query=-17.78%2C-63.18',
    );
    expect(abierta!.queryParameters['query'], '-17.78,-63.18');
    expect(find.text('No se pudo abrir Google Maps'), findsNothing);
  });

  testWidgets('si no se puede abrir, lo avisa', (tester) async {
    await _montar(tester, (_) async => false);
    await tester.tap(find.byKey(const ValueKey('abrir-en-google-maps')));
    await tester.pump();
    expect(find.text('No se pudo abrir Google Maps'), findsOneWidget);
  });
}
