import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/carga_chat_campo.dart';
import 'package:agroya/nucleo/ui/componentes/esqueleto_formas_campo.dart';
import 'package:agroya/nucleo/ui/componentes/separador_dia_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo) => MaterialApp(
  theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Scaffold(body: hijo),
);

void main() {
  testWidgets('el separador dice HOY para el día de hoy', (t) async {
    await t.pumpWidget(_app(SeparadorDiaCampo(dia: DateTime.now())));
    expect(find.text('HOY'), findsOneWidget);
  });

  testWidgets('el separador muestra la fecha en mayúsculas otro día', (
    t,
  ) async {
    await t.pumpWidget(_app(SeparadorDiaCampo(dia: DateTime(2020, 3, 5))));
    expect(find.text('5 MAR'), findsOneWidget);
  });

  test('mismoDia compara año, mes y día', () {
    expect(
      SeparadorDiaCampo.mismoDia(
        DateTime(2026, 1, 2, 8),
        DateTime(2026, 1, 2, 20),
      ),
      isTrue,
    );
    expect(
      SeparadorDiaCampo.mismoDia(DateTime(2026, 1, 2), DateTime(2025, 1, 2)),
      isFalse,
    );
  });

  testWidgets('la carga del chat muestra el esqueleto de burbujas', (t) async {
    await t.pumpWidget(_app(const CargaChatCampo()));
    expect(find.byType(EsqueletoBurbujasChat), findsOneWidget);
  });
}
