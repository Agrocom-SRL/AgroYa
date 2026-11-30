import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/geo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_punto_central_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

final _acercar = find.byKey(const ValueKey('mapa-acercar'));
final _alejar = find.byKey(const ValueKey('mapa-alejar'));

/// El mapa con el pin central y los controles de zoom, en un ámbito.
Future<List<GeoPunto>> _montar(
  WidgetTester tester, {
  bool reducido = true,
  double zoomInicial = 12,
}) async {
  ConfiguracionMapa.teselas = false;
  if (reducido) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  }
  addTearDown(() {
    tester.platformDispatcher.clearAllTestValues();
    ConfiguracionMapa.teselas = true;
  });
  final movidos = <GeoPunto>[];
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Scaffold(
        body: AmbitoMapaCampo(
          child: Stack(
            children: [
              MapaPuntoCentralCampo(
                inicial: const GeoPunto(-17.2, -62.65),
                alMover: movidos.add,
                etiqueta: 'Mapa',
                zoomInicial: zoomInicial,
              ),
              const Positioned(
                right: 8,
                top: 8,
                child: ControlesZoomMapaCampo(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return movidos;
}

MapCamera _camara(WidgetTester tester) => AmbitoMapaCampo.de(
  tester.element(find.byType(ControlesZoomMapaCampo)),
)!.controlador.camera;

bool _habilitado(WidgetTester tester, Finder boton) =>
    tester
        .widget<IconButton>(
          find.descendant(of: boton, matching: find.byType(IconButton)),
        )
        .onPressed !=
    null;

void main() {
  testWidgets('los botones son de 48 y se anuncian «Acercar/Alejar el mapa»', (
    tester,
  ) async {
    await _montar(tester);
    expect(find.byTooltip('Acercar el mapa'), findsOneWidget);
    expect(find.byTooltip('Alejar el mapa'), findsOneWidget);
    expect(tester.getSize(_acercar), const Size(48, 48));
    expect(tester.getSize(_alejar), const Size(48, 48));
    // + arriba de − en vertical.
    expect(
      tester.getTopLeft(_acercar).dy,
      lessThan(tester.getTopLeft(_alejar).dy),
    );
  });

  testWidgets('acercar y alejar cambian el zoom de a un nivel', (tester) async {
    final movidos = await _montar(tester);
    await tester.tap(_acercar);
    await tester.pump();
    expect(_camara(tester).zoom, 13);
    await tester.tap(_alejar);
    await tester.pump();
    await tester.tap(_alejar);
    await tester.pump();
    expect(_camara(tester).zoom, 11);
    // El centro no cambia: el punto elegido sigue bajo el pin.
    expect(movidos.last.latitud, closeTo(-17.2, 1e-6));
    expect(movidos.last.longitud, closeTo(-62.65, 1e-6));
  });

  testWidgets('en el zoom máximo y mínimo el botón se apaga', (tester) async {
    await _montar(tester, zoomInicial: AmbitoMapaCampo.zoomMaximo - 1);
    expect(_habilitado(tester, _acercar), isTrue);
    await tester.tap(_acercar);
    await tester.pump();
    expect(_camara(tester).zoom, AmbitoMapaCampo.zoomMaximo);
    expect(_habilitado(tester, _acercar), isFalse);
    expect(_habilitado(tester, _alejar), isTrue);
    expect(
      tester.getSemantics(find.byTooltip('Acercar el mapa')),
      isSemantics(isButton: true, isEnabled: false),
    );

    for (var i = 0; i < 20; i++) {
      if (!_habilitado(tester, _alejar)) break;
      await tester.tap(_alejar);
      await tester.pump();
    }
    expect(_camara(tester).zoom, AmbitoMapaCampo.zoomMinimo);
    expect(_habilitado(tester, _alejar), isFalse);
  });

  testWidgets('sin «reducir movimiento» el zoom se anima', (tester) async {
    await _montar(tester, reducido: false);
    await tester.tap(_acercar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final aMitad = _camara(tester).zoom;
    expect(aMitad, greaterThan(12));
    expect(aMitad, lessThan(13));
    await tester.pumpAndSettle();
    expect(_camara(tester).zoom, 13);
  });

  testWidgets('con «reducir movimiento» el zoom es un salto', (tester) async {
    await _montar(tester);
    await tester.tap(_acercar);
    await tester.pump();
    expect(_camara(tester).zoom, 13);
  });

  testWidgets('irA centra el mapa en el punto con el zoom pedido', (
    tester,
  ) async {
    final movidos = await _montar(tester);
    AmbitoMapaCampo.de(
      tester.element(find.byType(ControlesZoomMapaCampo)),
    )!.irA(const GeoPunto(-16.3597, -58.4004), 13);
    await tester.pump();
    expect(_camara(tester).zoom, 13);
    expect(movidos.last.latitud, closeTo(-16.3597, 1e-6));
    expect(movidos.last.longitud, closeTo(-58.4004, 1e-6));
  });

  testWidgets('fuera de un ámbito los controles no pintan nada', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ControlesZoomMapaCampo())),
    );
    expect(_acercar, findsNothing);
  });
}
