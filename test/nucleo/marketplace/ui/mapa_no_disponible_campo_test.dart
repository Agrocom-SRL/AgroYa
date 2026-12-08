import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_no_disponible_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
  home: Scaffold(body: hijo),
);

final _lote = Lote(
  id: 'lote-1',
  nombre: 'La Nena',
  ubicacion: 'Cuatro Cañadas',
  cultivo: 'Soja',
  hectareas: Decimal.parse('42.5'),
  poligono: const [
    GeoPunto(-17.70, -63.10),
    GeoPunto(-17.70, -63.08),
    GeoPunto(-17.72, -63.08),
  ],
);

void main() {
  testWidgets('la tarjeta dice «Mapa no disponible» y se lee completa', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(const SizedBox(height: 240, child: MapaNoDisponibleCampo())),
    );
    expect(find.text('Mapa no disponible'), findsOneWidget);
    expect(find.byIcon(Icons.map_outlined), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Mapa no disponible')),
      findsOneWidget,
    );
    semantica.dispose();
  });

  testWidgets('en una miniatura chica se encoge y no desborda', (tester) async {
    await tester.pumpWidget(
      _app(const SizedBox(height: 80, child: MapaNoDisponibleCampo())),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin Google Maps, MapaLote es la tarjeta sin lotes ni respaldo', (
    tester,
  ) async {
    expect(ConfiguracionMapa.usaGoogle(), isFalse);
    await tester.pumpWidget(
      _app(
        SizedBox(
          height: 240,
          child: MapaLote(lotes: [_lote], seleccionado: _lote),
        ),
      ),
    );
    expect(find.byType(MapaNoDisponibleCampo), findsOneWidget);
  });
}
