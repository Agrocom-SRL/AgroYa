import 'dart:async';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _alto = 800.0;

/// La barra de tres botones de Android (o el indicador de inicio de iOS)
/// con la app de borde a borde: ~48 dp abajo.
const _barra = 48.0;

void _pantallaConBarra(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, _alto);
  tester.view.devicePixelRatio = 1;
  tester.view.viewPadding = const FakeViewPadding(bottom: _barra);
  tester.view.padding = const FakeViewPadding(bottom: _barra);
  addTearDown(tester.view.reset);
}

Widget _app(Widget home) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: home,
);

Future<void> _montarHoja(
  WidgetTester tester,
  ControladorMapaConHojaCampo controlador, {
  Widget? pie,
}) async {
  _pantallaConBarra(tester);
  await tester.pumpWidget(
    _app(
      Scaffold(
        body: MapaConHojaCampo(
          controlador: controlador,
          titulo: '¿Dónde fumigamos?',
          conMiUbicacion: true,
          pie: pie,
          mapa: const ColoredBox(color: Colors.green),
          hoja: [
            for (var i = 0; i < 6; i++)
              SizedBox(height: 120, child: Text('Fila $i')),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('en su altura mínima, el título de la hoja queda sobre la '
      'barra del sistema', (tester) async {
    final controlador = ControladorMapaConHojaCampo();
    addTearDown(controlador.dispose);
    await _montarHoja(tester, controlador);

    unawaited(controlador.irA(PosicionHojaCampo.minima));
    await tester.pumpAndSettle();

    final titulo = tester.getRect(find.text('¿Dónde fumigamos?'));
    expect(titulo.bottom, lessThanOrEqualTo(_alto - _barra));
    // «Usar mi ubicación» va sobre la hoja, también lejos de la barra.
    final boton = tester.getRect(
      find.byKey(const ValueKey('mapa-mi-ubicacion')),
    );
    expect(boton.bottom, lessThan(titulo.top));
  });

  testWidgets('a pantalla completa, lo último de la lista se puede llevar '
      'por encima de la barra', (tester) async {
    final controlador = ControladorMapaConHojaCampo();
    addTearDown(controlador.dispose);
    await _montarHoja(tester, controlador);

    unawaited(controlador.irA(PosicionHojaCampo.completa));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Fila 5'),
      find.byKey(const ValueKey('mapa-con-hoja-lista')),
      const Offset(0, -200),
    );
    await tester.drag(
      find.byKey(const ValueKey('mapa-con-hoja-lista')),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Fila 5')).bottom,
      lessThanOrEqualTo(_alto - _barra),
    );
  });

  testWidgets('con pie, la acción queda sobre la barra', (tester) async {
    final controlador = ControladorMapaConHojaCampo();
    addTearDown(controlador.dispose);
    await _montarHoja(
      tester,
      controlador,
      pie: FilledButton(onPressed: () {}, child: const Text('Agregar')),
    );
    expect(
      tester.getRect(find.byType(FilledButton)).bottom,
      lessThanOrEqualTo(_alto - _barra),
    );
  });

  testWidgets('un mapa de Google que llega al borde corre su logo sobre la '
      'barra; uno que no llega, no', (tester) async {
    _pantallaConBarra(tester);
    final medidas = <String, EdgeInsets>{};
    Widget mapa(String nombre) => RellenoSistemaMapaCampo(
      builder: (context, sistema) {
        medidas[nombre] = sistema;
        return const SizedBox.expand();
      },
    );
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            SizedBox(height: 200, child: mapa('tarjeta')),
            Expanded(child: mapa('completo')),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(medidas['completo'], const EdgeInsets.only(bottom: _barra));
    expect(medidas['tarjeta'], EdgeInsets.zero);
  });
}
