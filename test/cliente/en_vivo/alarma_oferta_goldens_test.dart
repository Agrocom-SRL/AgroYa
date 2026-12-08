// La alarma de «un operador aceptó tu solicitud» y el banner de oferta nueva
// del cliente, en el claro del cliente a 360 x 640 y 412 x 915, con la fuente
// real. Los goldens solo corren en macOS; el resto corre en cualquier
// plataforma.

import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/en_vivo/presentation/alarma_oferta_pantalla.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

final bool _conGoldens = Platform.isMacOS;

const _chico = Size(360, 640);
const _grande = Size(412, 915);

AlertaCliente _alerta() => AlertaCliente(
  Aviso(
    id: 1,
    tipo: 'oferta_recibida',
    titulo: 'Un operador aceptó tu precio de Bs 85 por hectárea',
    recursoTipo: 'solicitud',
    recursoId: 40,
    leida: false,
    creadaEn: DateTime(2026, 12, 8, 10),
  ),
  pantallaCompleta: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Future<void> fuente(String familia, String ruta) async {
      final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
      await cargador.load();
    }

    await fuente('Manrope', 'assets/fonts/Manrope.ttf');
    await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  Future<void> montar(
    WidgetTester tester, {
    Size tamano = _grande,
    double escala = 1.0,
    ValueChanged<RespuestaAlarmaCliente>? alResponder,
  }) async {
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: AlarmaOfertaPantalla(
          alerta: _alerta(),
          alResponder: alResponder ?? (_) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  for (final tamano in {'360x640': _chico, '412x915': _grande}.entries) {
    testWidgets('alarma de oferta aceptada, claro a ${tamano.key}', (
      tester,
    ) async {
      await montar(tester, tamano: tamano.value);
      expect(
        find.text('Un operador aceptó tu precio de Bs 85 por hectárea'),
        findsOneWidget,
      );
      expect(find.text('Ver oferta'), findsOneWidget);
      expect(find.text('Ahora no'), findsOneWidget);
      if (!_conGoldens) return;
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/alarma_oferta_claro_${tamano.key}_x2.png'),
      );
    });
  }

  testWidgets('con el texto al 200 % no se desborda y se puede responder', (
    tester,
  ) async {
    final respuestas = <RespuestaAlarmaCliente>[];
    await montar(
      tester,
      tamano: _chico,
      escala: 2,
      alResponder: respuestas.add,
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Ver oferta'));
    await tester.tap(find.text('Ver oferta'));
    await tester.tap(find.text('Ahora no'));
    expect(respuestas, [
      RespuestaAlarmaCliente.ver,
      RespuestaAlarmaCliente.ahoraNo,
    ]);
  });

  testWidgets('los botones miden al menos 48 y llevan etiqueta', (
    tester,
  ) async {
    await montar(tester);
    final semantics = tester.ensureSemantics();
    for (final texto in ['Ver oferta', 'Ahora no']) {
      final tam = tester.getSize(
        find.ancestor(
          of: find.text(texto),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(tam.height, greaterThanOrEqualTo(48), reason: texto);
    }
    expect(
      find.bySemanticsLabel('Alarma: un operador aceptó tu solicitud'),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
