import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/geo.dart';
import 'package:agroya/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _acercar = find.byKey(const ValueKey('mapa-acercar'));
final _alejar = find.byKey(const ValueKey('mapa-alejar'));

/// Un mapa de mentira: guarda su zoom y avisa cada cambio, como el de
/// Google Maps conectado al ámbito.
class _MotorFalso implements MotorMapaCampo {
  _MotorFalso(this.zoom);

  double zoom;
  bool? ultimoAnimado;
  final movimientos = <(GeoPunto, double)>[];
  ValueChanged<double>? _aviso;

  @override
  set alCambiarZoom(ValueChanged<double>? aviso) {
    _aviso = aviso;
    aviso?.call(zoom);
  }

  @override
  void moverA(GeoPunto centro, double zoom, {required bool animado}) {
    movimientos.add((centro, zoom));
    this.zoom = zoom;
    _aviso?.call(zoom);
  }

  @override
  void zoomA(double zoom, {required bool animado}) {
    ultimoAnimado = animado;
    this.zoom = zoom;
    _aviso?.call(zoom);
  }

  @override
  Future<void> encuadrar(
    List<GeoPunto> puntos, {
    required EdgeInsets relleno,
    required double zoomMaximo,
    bool animado = false,
  }) async {}
}

/// El ámbito con los controles de zoom y un mapa de mentira conectado.
Future<_MotorFalso> _montar(
  WidgetTester tester, {
  bool reducido = true,
  double zoomInicial = 12,
}) async {
  if (reducido) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  }
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final motor = _MotorFalso(zoomInicial);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Scaffold(
        body: AmbitoMapaCampo(
          child: const Stack(
            children: [
              Positioned(right: 8, top: 8, child: ControlesZoomMapaCampo()),
            ],
          ),
        ),
      ),
    ),
  );
  AmbitoMapaCampo.de(
    tester.element(find.byType(ControlesZoomMapaCampo)),
  )!.vincularMotor(motor);
  await tester.pump();
  return motor;
}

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
    final motor = await _montar(tester);
    await tester.tap(_acercar);
    await tester.pump();
    expect(motor.zoom, 13);
    await tester.tap(_alejar);
    await tester.pump();
    await tester.tap(_alejar);
    await tester.pump();
    expect(motor.zoom, 11);
  });

  testWidgets('en el zoom máximo y mínimo el botón se apaga', (tester) async {
    final motor = await _montar(
      tester,
      zoomInicial: AmbitoMapaCampo.zoomMaximo - 1,
    );
    expect(_habilitado(tester, _acercar), isTrue);
    await tester.tap(_acercar);
    await tester.pump();
    expect(motor.zoom, AmbitoMapaCampo.zoomMaximo);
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
    expect(motor.zoom, AmbitoMapaCampo.zoomMinimo);
    expect(_habilitado(tester, _alejar), isFalse);
  });

  testWidgets('el zoom se anima salvo con «reducir movimiento»', (
    tester,
  ) async {
    final animado = await _montar(tester, reducido: false);
    await tester.tap(_acercar);
    await tester.pump();
    expect(animado.ultimoAnimado, isTrue);
  });

  testWidgets('con «reducir movimiento» el zoom es un salto', (tester) async {
    final motor = await _montar(tester);
    await tester.tap(_acercar);
    await tester.pump();
    expect(motor.ultimoAnimado, isFalse);
  });

  testWidgets('irA centra el mapa en el punto con el zoom pedido', (
    tester,
  ) async {
    final motor = await _montar(tester);
    AmbitoMapaCampo.de(
      tester.element(find.byType(ControlesZoomMapaCampo)),
    )!.irA(const GeoPunto(-16.3597, -58.4004), 13);
    await tester.pump();
    expect(motor.movimientos.single, (const GeoPunto(-16.3597, -58.4004), 13));
    expect(motor.zoom, 13);
  });

  testWidgets('sin mapa conectado los botones no hacen nada ni fallan', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          body: AmbitoMapaCampo(child: const ControlesZoomMapaCampo()),
        ),
      ),
    );
    await tester.tap(_acercar);
    await tester.pump();
    expect(tester.takeException(), isNull);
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
