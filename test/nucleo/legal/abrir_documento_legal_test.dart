import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/legal/domain/legal.dart';
import 'package:agrocom_field/nucleo/legal/presentation/bloque_legal_registro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _doc = DocumentoLegal(
  version: '2026-1',
  url: 'https://agrocom.test/terminos',
);

Future<void> _montar(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Builder(
        builder: (context) => TextButton(
          key: const Key('abrir'),
          onPressed: () => mostrarDocumentoLegal(
            context,
            titulo: 'Términos',
            documento: _doc,
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('abrir')));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  final original = abridorDeEnlaces;
  tearDown(() => abridorDeEnlaces = original);

  testWidgets('abre la dirección del documento en el navegador', (
    tester,
  ) async {
    final abiertas = <Uri>[];
    abridorDeEnlaces = (url) async {
      abiertas.add(url);
      return true;
    };
    await _montar(tester);
    expect(abiertas, [Uri.parse('https://agrocom.test/terminos')]);
    expect(find.byKey(const Key('registro-legal-url')), findsNothing);
  });

  testWidgets('si no se puede abrir, muestra la hoja con la dirección', (
    tester,
  ) async {
    abridorDeEnlaces = (_) async => false;
    await _montar(tester);
    expect(find.byKey(const Key('registro-legal-url')), findsOneWidget);
    expect(find.byKey(const Key('registro-legal-copiar')), findsOneWidget);
  });
}
