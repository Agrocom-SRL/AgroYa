// Carga uniforme al enviar: el botón con estado `enviando`, la capa que
// cubre la pantalla y el helper `enviarConCarga`. Los golden se regeneran con
//   flutter test --update-goldens test/nucleo/ui/componentes/carga_al_enviar_test.dart
// y se revisan a ojo antes de commitear.

import 'dart:async';
import 'dart:io' show Platform;

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui' show Tristate;
import 'package:flutter_test/flutter_test.dart';

final bool _saltar = !Platform.isMacOS;

Future<void> _cargarFuentes() async {
  for (final (familia, ruta) in const [
    ('Manrope', 'assets/fonts/Manrope.ttf'),
    ('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(familia)..addFont(rootBundle.load(ruta))).load();
  }
}

Widget _app(
  Widget hijo, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Flavor flavor = Flavor.cliente,
  bool sinAnimar = false,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
  builder: (context, h) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: sinAnimar),
    child: h!,
  ),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: hijo),
  ),
);

void main() {
  group('BotonPrimarioCampo enviando', () {
    testWidgets('muestra el gerundio con indicador y conserva el tamaño', (
      tester,
    ) async {
      Widget boton(bool enviando) => _app(
        Center(
          child: BotonPrimarioCampo(
            texto: 'Guardar',
            enviando: enviando,
            textoEnviando: 'Guardando…',
            onPressed: () {},
          ),
        ),
      );
      await tester.pumpWidget(boton(false));
      final reposo = tester.getSize(find.byType(FilledButton));
      await tester.pumpWidget(boton(true));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Guardando…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.getSize(find.byType(FilledButton)), reposo);
    });

    testWidgets('bloquea el doble toque', (tester) async {
      var toques = 0;
      await tester.pumpWidget(
        _app(
          BotonPrimarioCampo(
            texto: 'Guardar',
            enviando: true,
            onPressed: () => toques++,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      expect(toques, 0);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
    });

    testWidgets('anuncia el gerundio como región viva', (tester) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          BotonPrimarioCampo(
            texto: 'Guardar',
            enviando: true,
            textoEnviando: 'Guardando…',
            onPressed: () {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final nodo = tester.getSemantics(find.bySemanticsLabel('Guardando…'));
      expect(nodo.flagsCollection.isLiveRegion, isTrue);
      expect(nodo.flagsCollection.isEnabled, Tristate.isFalse);
      semantica.dispose();
    });

    testWidgets('con movimiento reducido el cambio es inmediato', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          BotonPrimarioCampo(
            texto: 'Guardar',
            enviando: true,
            textoEnviando: 'Guardando…',
            onPressed: () {},
          ),
          sinAnimar: true,
        ),
      );
      await tester.pump();
      final opacidad = tester.widget<Opacity>(
        find.ancestor(
          of: find.text('Guardando…'),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacidad.opacity, 1);
    });
  });

  testWidgets(
    'BotonSecundarioCampo enviando se deshabilita y dice el gerundio',
    (tester) async {
      var toques = 0;
      await tester.pumpWidget(
        _app(
          BotonSecundarioCampo(
            texto: 'Rechazar',
            enviando: true,
            textoEnviando: 'Rechazando…',
            onPressed: () => toques++,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(OutlinedButton), warnIfMissed: false);
      expect(toques, 0);
      expect(find.text('Rechazando…'), findsOneWidget);
    },
  );

  group('enviarConCarga', () {
    testWidgets('cubre la pantalla, bloquea atrás y se quita al terminar', (
      tester,
    ) async {
      final completador = Completer<int>();
      late BuildContext contexto;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (c) {
              contexto = c;
              return const SizedBox();
            },
          ),
        ),
      );
      final futuro = enviarConCarga(
        contexto,
        () => completador.future,
        mensaje: 'Publicando tu solicitud…',
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Publicando tu solicitud…'), findsOneWidget);
      // Atrás no la quita.
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Publicando tu solicitud…'), findsOneWidget);
      completador.complete(7);
      expect(await futuro, 7);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Publicando tu solicitud…'), findsNothing);
    });

    testWidgets('si falla, quita la capa y relanza el error', (tester) async {
      late BuildContext contexto;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (c) {
              contexto = c;
              return const SizedBox();
            },
          ),
        ),
      );
      final futuro = enviarConCarga<void>(
        contexto,
        () async => throw StateError('falló'),
      );
      await expectLater(futuro, throwsStateError);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(CapaEnviandoCampo), findsNothing);
    });
  });

  testWidgets('PantallaEnviandoCampo cubre al hijo solo mientras envía', (
    tester,
  ) async {
    Widget pantalla(bool enviando) => _app(
      PantallaEnviandoCampo(
        enviando: enviando,
        mensaje: 'Subiendo fotos…',
        child: const Text('formulario'),
      ),
    );
    await tester.pumpWidget(pantalla(false));
    expect(find.byType(CapaEnviandoCampo), findsNothing);
    await tester.pumpWidget(pantalla(true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CapaEnviandoCampo), findsOneWidget);
    expect(find.text('formulario'), findsOneWidget);
  });

  testWidgets('la capa con progreso conocido muestra la barra determinada', (
    tester,
  ) async {
    final progreso = ValueNotifier<double?>(0.4);
    await tester.pumpWidget(
      _app(CapaEnviandoCampo(mensaje: 'Subiendo fotos…', progreso: progreso)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('40 %'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.4,
    );
  });

  group('golden', () {
    Future<void> montar(
      WidgetTester tester,
      ModoVisualCampo modo,
      Flavor flavor,
    ) async {
      await _cargarFuentes();
      tester.view.physicalSize = const Size(360, 400) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BotonPrimarioCampo(
                    texto: 'Guardar',
                    anchoCompleto: true,
                    enviando: true,
                    textoEnviando: 'Guardando…',
                    onPressed: () {},
                  ),
                  const SizedBox(height: 12),
                  BotonSecundarioCampo(
                    texto: 'Rechazar',
                    anchoCompleto: true,
                    enviando: true,
                    textoEnviando: 'Rechazando…',
                    onPressed: () {},
                  ),
                ],
              ),
              const Positioned.fill(
                top: 120,
                child: CapaEnviandoCampo(mensaje: 'Publicando tu solicitud…'),
              ),
            ],
          ),
          modo: modo,
          flavor: flavor,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }

    for (final (nombre, modo, flavor) in [
      ('claro', ModoVisualCampo.claro, Flavor.cliente),
      ('oscuro', ModoVisualCampo.oscuro, Flavor.cliente),
    ]) {
      testWidgets('boton y capa enviando, $nombre', (tester) async {
        await montar(tester, modo, flavor);
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/carga_al_enviar_$nombre.png'),
        );
      }, skip: _saltar);
    }
  });
}
