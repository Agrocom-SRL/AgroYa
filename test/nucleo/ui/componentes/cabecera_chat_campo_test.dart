import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/cabecera_chat_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Flavor flavor, double escala) => MaterialApp(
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
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(escala)),
    child: hijo!,
  ),
  home: Scaffold(
    body: Column(
      children: [
        CabeceraChatCampo(
          titulo: 'Operador con un nombre larguísimo que no cabe en la banda',
          detalle: 'El Tajibo Norte · en acuerdo con un texto muy largo',
          alVolver: () {},
        ),
      ],
    ),
  ),
);

void main() {
  // La misma cabecera en las dos apps: una fila y una línea de detalle, que
  // a 200 % no pasa de la cuarta parte de un teléfono de 360 × 640.
  for (final flavor in Flavor.values) {
    testWidgets('chat: cabecera compacta a x2 en $flavor', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(flavor, 2));
      await tester.pump();
      expect(find.byKey(const ValueKey('cabecera-volver')), findsOneWidget);
      final alto = tester.getSize(find.byKey(const ValueKey('chat-cabecera')));
      expect(alto.height, lessThan(640 * 0.25));
      expect(tester.takeException(), isNull);
    });
  }
}
