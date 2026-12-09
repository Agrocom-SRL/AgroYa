// La tarjeta de «Mis solicitudes» ofrece «Calificar» solo si el servidor lo
// dice (`calificacion`): con `ya_califico`, sin poder o sin el bloque queda
// con su estado final. Tocar el cuerpo no dispara «Calificar».

import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/tarjeta_solicitud.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';

Solicitud _finalizada(Map<String, Object?>? calificacion) =>
    MapeoSolicitud.solicitud({
      ...solicitudJson(id: 7, estado: 'finalizada'),
      'calificacion': ?calificacion,
    });

void main() {
  Future<List<int>> abrir(
    WidgetTester tester,
    Solicitud s, {
    double escala = 1,
  }) async {
    final toques = [0, 0];
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: TarjetaSolicitud(
              solicitud: s,
              onTap: () => toques[1]++,
              onCalificar: () => toques[0]++,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return toques;
  }

  final calificar = find.byKey(const ValueKey('tarjeta-calificar'));
  const puede = {
    'puede_calificar': true,
    'vence_en': '2026-12-15T12:00:00+00:00',
    'ya_califico': false,
  };

  testWidgets('con puede_calificar muestra «Calificar» y lo dispara', (
    tester,
  ) async {
    final toques = await abrir(tester, _finalizada(puede));
    expect(calificar, findsOneWidget);
    expect(find.text('Calificar'), findsOneWidget);
    expect(tester.getSize(calificar).height, greaterThanOrEqualTo(48));
    await tester.tap(calificar);
    expect(toques, [1, 0]);
  });

  testWidgets('tocar el cuerpo no salta a calificar', (tester) async {
    final s = _finalizada(puede);
    final toques = await abrir(tester, s);
    await tester.tap(find.text(s.lote.nombre).first);
    expect(toques, [0, 1]);
  });

  testWidgets('con ya_califico queda con su estado final', (tester) async {
    await abrir(
      tester,
      _finalizada({
        'puede_calificar': false,
        'vence_en': null,
        'ya_califico': true,
      }),
    );
    expect(calificar, findsNothing);
  });

  testWidgets('sin el bloque (servidor viejo) no se ofrece', (tester) async {
    await abrir(tester, _finalizada(null));
    expect(calificar, findsNothing);
  });

  testWidgets('a texto x2 en 360 x 640 no se corta', (tester) async {
    await abrir(tester, _finalizada(puede), escala: 2);
    expect(tester.takeException(), isNull);
    expect(calificar, findsOneWidget);
  });
}
