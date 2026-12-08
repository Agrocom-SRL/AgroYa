// Componentes de negociación de la identidad Industrial AgTech: comportamiento.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _cargarFuente(String familia, String ruta) async {
  final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
  await cargador.load();
}

Widget _envolver(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  debugShowCheckedModeBanner: false,
  theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
  home: MediaQuery(
    data: const MediaQueryData(size: Size(390, 844), disableAnimations: true),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _cargarFuente('Manrope', 'assets/fonts/Manrope.ttf');
    await _cargarFuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await _cargarFuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  testWidgets('la burbuja anuncia ronda, autor, precio y turno', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(
      _envolver(
        const BurbujaNegociacionCampo(
          autor: AutorRonda.operador,
          ronda: 2,
          precioPorHectarea: '95',
          total: '8.550',
          esTurno: true,
        ),
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp('Ronda 2 de 5, operador: 95 bolivianos')),
      findsOneWidget,
    );
    expect(find.text('R2 · OPERADOR'), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('el banner sin señal lleva el prefijo y avisa al lector', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envolver(const BannerSinSenalCampo(mensaje: 'se guarda en cola.')),
    );
    expect(find.text('Sin señal · se guarda en cola.'), findsOneWidget);
  });

  testWidgets('la hoja inferior se abre y muestra su contenido', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envolver(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => mostrarHojaInferiorCampo<void>(
              context: context,
              builder: (_) => const Text('Contenido de la hoja'),
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Contenido de la hoja'), findsOneWidget);
    expect(find.byType(HojaInferiorCampo), findsOneWidget);
  });
}
