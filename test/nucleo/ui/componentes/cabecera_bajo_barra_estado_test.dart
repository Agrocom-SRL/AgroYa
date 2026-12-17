// La cabecera verde llega a sangre bajo la barra de estado: su fondo arranca
// en y=0, la flecha y el título quedan bajo el inset superior y la barra
// queda transparente con íconos claros. Si la barra pidiera un color (o lo
// dejara sin fijar, como `SystemUiOverlayStyle.light`), Android < 15
// conserva el color opaco de la pantalla anterior (el fondo del Inicio) y
// tapa la banda con una franja blanca (Xiaomi, Mis cultivos).

import 'package:agroya/cliente/comun/presentation/cabecera_pagina_cliente.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _inset = 32.0;

Future<void> _montar(
  WidgetTester tester,
  Widget pagina, {
  required Flavor flavor,
  required ModoVisualCampo modo,
}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: _inset);
  tester.view.viewPadding = const FakeViewPadding(top: _inset);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
      home: const Scaffold(body: SizedBox()),
    ),
  );
  final navegador = tester.state<NavigatorState>(find.byType(Navigator));
  navegador.push(MaterialPageRoute<void>(builder: (_) => pagina));
  await tester.pumpAndSettle();
}

void _verificar(WidgetTester tester, String titulo) {
  final cabecera = find.byType(CabeceraVerdeCampo);
  expect(tester.getRect(cabecera).top, 0, reason: 'el verde arranca en y=0');
  expect(
    tester.getRect(find.text(titulo)).top,
    greaterThanOrEqualTo(_inset),
    reason: 'el título va bajo la barra de estado',
  );
  expect(
    tester.getRect(find.byKey(const ValueKey('cabecera-volver'))).top,
    greaterThanOrEqualTo(_inset),
  );
  final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
    find
        .descendant(
          of: cabecera,
          matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        )
        .first,
  );
  expect(region.value.statusBarColor, Colors.transparent);
  expect(region.value.statusBarIconBrightness, Brightness.light);
  expect(region.value.statusBarBrightness, Brightness.dark);
  // La barra de navegación no se pinta de negro bajo la página.
  expect(region.value.systemNavigationBarColor, Colors.transparent);
}

void main() {
  for (final flavor in Flavor.values) {
    for (final modo in ModoVisualCampo.values) {
      testWidgets('$flavor ${modo.name}: PaginaPerfilCampo a sangre', (
        tester,
      ) async {
        await _montar(
          tester,
          const PaginaPerfilCampo(titulo: 'Mis cultivos', cuerpo: SizedBox()),
          flavor: flavor,
          modo: modo,
        );
        _verificar(tester, 'Mis cultivos');
      });
    }
  }

  testWidgets('CabeceraPaginaCliente a sangre', (tester) async {
    await _montar(
      tester,
      const Scaffold(
        body: Column(
          children: [CabeceraPaginaCliente(titulo: 'Mis solicitudes')],
        ),
      ),
      flavor: Flavor.cliente,
      modo: ModoVisualCampo.claro,
    );
    _verificar(tester, 'Mis solicitudes');
  });

  test('sobreBanda: transparente, íconos claros, navegación según el tema', () {
    for (final brillo in Brightness.values) {
      final estilo = BarrasSistemaCampo.sobreBanda(brillo);
      expect(estilo.statusBarColor, Colors.transparent);
      expect(estilo.statusBarIconBrightness, Brightness.light);
      expect(
        estilo.systemNavigationBarIconBrightness,
        BarrasSistemaCampo.estilo(brillo).systemNavigationBarIconBrightness,
      );
    }
  });
}
