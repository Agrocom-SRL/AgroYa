import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/entorno/api_base_url.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (caso, referencia, esperada) in [
    (
      'relativa se completa con la base de la API',
      '/api/personas/7/foto?expires=1&signature=a',
      '$apiBaseUrl/api/personas/7/foto?expires=1&signature=a',
    ),
    (
      'absoluta queda igual',
      'https://cdn.ejemplo.test/f.jpg?firma=a',
      'https://cdn.ejemplo.test/f.jpg?firma=a',
    ),
  ]) {
    testWidgets('ImagenRedCampo: una URL $caso', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: ImagenRedCampo(referencia: referencia)),
      );
      final imagen = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(imagen.imageUrl, esperada);
      expect(imagen.cacheKey, isNull);
    });
  }

  testWidgets('ImagenRedCampo con un recurso inexistente cae al ícono', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 40,
            height: 40,
            child: ImagenRedCampo(referencia: 'assets/no_existe.png'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.image_outlined), findsOneWidget);
  });

  testWidgets('EsqueletoListaCampo anuncia «Cargando»', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: EsqueletoListaCampo(
            bloques: [BloqueEsqueleto(alto: 20), BloqueEsqueleto(alto: 40)],
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Cargando'), findsOneWidget);
  });
}
