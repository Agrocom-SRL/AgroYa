import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/estado_falla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

void main() {
  testWidgets(
    'a x2 en 360x640 el detalle se lee entero y el botón no lo tapa',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearAllTestValues();
      });
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          home: Scaffold(
            body: EstadoFalla(sinConexion: true, alReintentar: () {}),
          ),
        ),
      );
      await tester.pump();

      final boton = find.byKey(const ValueKey('estado-reintentar'));
      expect(boton, findsOneWidget);
      final detalle = find.textContaining('Necesitamos señal');
      expect(detalle, findsOneWidget);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      final rb = tester.getRect(boton);
      final rd = tester.getRect(detalle);
      final pantalla = Offset.zero & const Size(360, 640);
      expect(
        pantalla.contains(rb.topLeft) && pantalla.contains(rb.bottomRight),
        isTrue,
      );
      expect(
        pantalla.contains(rd.topLeft) && pantalla.contains(rd.bottomRight),
        isTrue,
      );
      expect(rd.bottom, lessThanOrEqualTo(rb.top));
    },
  );
}
