import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/ui/vacio_chat_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _titulo = 'Todavía no hay mensajes en esta conversación';

Widget _app(Flavor flavor) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(
    modo: flavor == Flavor.cliente
        ? ModoVisualCampo.claro
        : ModoVisualCampo.oscuro,
    flavor: flavor,
  ),
  builder: (context, hijo) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(2)),
    child: hijo!,
  ),
  home: Scaffold(
    body: Column(
      children: [
        const Expanded(
          child: VacioChatCampo(
            titulo: _titulo,
            detalle: 'Escríbele para coordinar el día de la visita.',
          ),
        ),
        Container(height: 120, color: Colors.grey),
      ],
    ),
  ),
);

void main() {
  for (final flavor in Flavor.values) {
    testWidgets('vacío del chat a x2 en 360×640 sin recorte en $flavor', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(flavor));
      await tester.pump();
      final titulo = find.text(_titulo);
      expect(titulo, findsOneWidget);
      final parrafo = tester.renderObject<RenderParagraph>(titulo);
      expect(parrafo.didExceedMaxLines, isFalse);
      expect(parrafo.text.toPlainText(), _titulo);
      expect(tester.takeException(), isNull);
    });
  }
}
