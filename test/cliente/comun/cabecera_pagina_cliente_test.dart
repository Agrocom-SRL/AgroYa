import 'package:agrocom_field/cliente/comun/presentation/cabecera_pagina_cliente.dart';
import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/chip_estado_marketplace.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget pagina, {double escala = 1}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(
    modo: ModoVisualCampo.claro,
    flavor: Flavor.cliente,
  ),
  builder: (context, hijo) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(escala)),
    child: hijo!,
  ),
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => Scaffold(body: pagina)),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  ),
);

const _cabecera = Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    CabeceraPaginaCliente(
      titulo: 'Seguimiento',
      pastillas: [
        PastillaCabecera('El Tajibo Norte', icono: Icons.landscape_outlined),
        PastillaCabecera(
          '2 por responder',
          icono: Icons.reply_rounded,
          atencion: true,
        ),
      ],
    ),
  ],
);

Future<void> _abrir(WidgetTester tester, {double escala = 1}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(_cabecera, escala: escala));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('banda de pasto con el título, la flecha de volver y las '
      'pastillas bajo el título', (tester) async {
    await _abrir(tester);

    expect(find.byType(FondoPastoCampo), findsOneWidget);
    final cabecera = tester.widget<CabeceraVerdeCampo>(
      find.byType(CabeceraVerdeCampo),
    );
    expect(cabecera.conPasto, isTrue);
    expect(cabecera.subtitulo, isNull, reason: 'nada gris sobre el pasto');
    expect(cabecera.dato, isNull, reason: 'nada en la esquina');

    final titulo = tester.getRect(find.text('Seguimiento'));
    final pastilla = tester.getRect(
      find.ancestor(
        of: find.text('El Tajibo Norte'),
        matching: find.byType(ChipEstadoMarketplace),
      ),
    );
    expect(pastilla.top, greaterThan(titulo.bottom));
    // Las pastillas alinean con el título, no con la flecha.
    expect(pastilla.left, moreOrLessEquals(titulo.left, epsilon: 1));

    // Lo que pide atención va en ámbar; el dato, en blanco.
    final tonos = tester
        .widgetList<ChipEstadoMarketplace>(find.byType(ChipEstadoMarketplace))
        .map((c) => c.tono);
    expect(tonos, [TonoEstado.sobreFoto, TonoEstado.atencion]);

    await tester.tap(find.byKey(const ValueKey('cabecera-volver')));
    await tester.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget);
  });

  testWidgets('al 200 % no desborda en un teléfono chico', (tester) async {
    await _abrir(tester, escala: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('2 por responder'), findsOneWidget);
  });
}
