// La hoja de precio del cliente: con la nota opcional «¿Por qué este precio?»
// devuelve precio y justificación; sin ella, no muestra el campo.

import 'package:agrocom_field/cliente/comun/presentation/hoja_precio.dart';
import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<PrecioEscrito?> _abrir(
  WidgetTester tester, {
  required bool conJustificacion,
  required Future<void> Function() interactuar,
}) async {
  PrecioEscrito? resultado;
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(
        modo: ModoVisualCampo.claro,
        flavor: Flavor.cliente,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => resultado = await mostrarHojaPrecio(
              context,
              titulo: 'Cambiar precio',
              textoAccion: 'Guardar precio',
              hectareas: Decimal.parse('100'),
              inicial: Decimal.parse('110'),
              conJustificacion: conJustificacion,
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  await interactuar();
  return resultado;
}

void main() {
  testWidgets('con nota devuelve el precio y la justificación recortada', (
    tester,
  ) async {
    final r = await _abrir(
      tester,
      conJustificacion: true,
      interactuar: () async {
        await tester.enterText(
          find.byKey(const ValueKey('campo-justificacion-precio')),
          '  Lote plano y con buen acceso  ',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('hoja-precio-enviar')),
        );
        await tester.tap(find.byKey(const ValueKey('hoja-precio-enviar')));
        await tester.pumpAndSettle();
      },
    );
    expect(r?.precio, Decimal.parse('110'));
    expect(r?.justificacion, 'Lote plano y con buen acceso');
  });

  testWidgets('la nota es opcional: vacía devuelve null', (tester) async {
    final r = await _abrir(
      tester,
      conJustificacion: true,
      interactuar: () async {
        await tester.ensureVisible(
          find.byKey(const ValueKey('hoja-precio-enviar')),
        );
        await tester.tap(find.byKey(const ValueKey('hoja-precio-enviar')));
        await tester.pumpAndSettle();
      },
    );
    expect(r?.precio, Decimal.parse('110'));
    expect(r?.justificacion, isNull);
  });

  testWidgets('sin la opción no muestra el campo de la nota', (tester) async {
    await _abrir(
      tester,
      conJustificacion: false,
      interactuar: () async {
        expect(
          find.byKey(const ValueKey('campo-justificacion-precio')),
          findsNothing,
        );
      },
    );
  });
}
