import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/ui/redactor_chat_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Flavor flavor,
  TextEditingController campo, {
  double escala = 1,
  bool enviando = false,
  bool soloLectura = false,
  String? aviso,
  VoidCallback? alEnviar,
  VoidCallback? alAdjuntar,
}) => MaterialApp(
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
        const Expanded(child: SizedBox()),
        RedactorChatCampo(
          campo: campo,
          enviando: enviando,
          soloLectura: soloLectura,
          aviso: aviso,
          alEnviar: alEnviar ?? () {},
          alAdjuntar: alAdjuntar ?? () {},
        ),
      ],
    ),
  ),
);

void main() {
  late TextEditingController campo;
  setUp(() => campo = TextEditingController());
  tearDown(() => campo.dispose());

  VoidCallback? botonEnviar(WidgetTester t) =>
      t.widget<IconButton>(find.byKey(const ValueKey('chat-enviar'))).onPressed;

  testWidgets(
    'enviar está apagado con el texto vacío y se enciende al escribir',
    (tester) async {
      var enviados = 0;
      await tester.pumpWidget(
        _app(Flavor.cliente, campo, alEnviar: () => enviados++),
      );
      expect(botonEnviar(tester), isNull);
      await tester.enterText(find.byKey(const ValueKey('chat-campo')), 'Hola');
      await tester.pump();
      expect(botonEnviar(tester), isNotNull);
      await tester.tap(find.byKey(const ValueKey('chat-enviar')));
      expect(enviados, 1);
    },
  );

  testWidgets('adjuntar una foto avisa a la pantalla', (tester) async {
    var adjuntos = 0;
    await tester.pumpWidget(
      _app(Flavor.operador, campo, alAdjuntar: () => adjuntos++),
    );
    await tester.tap(find.byKey(const ValueKey('chat-adjuntar')));
    expect(adjuntos, 1);
  });

  testWidgets('con un envío en curso no se adjunta ni se envía', (
    tester,
  ) async {
    campo.text = 'Hola';
    await tester.pumpWidget(_app(Flavor.cliente, campo, enviando: true));
    expect(botonEnviar(tester), isNull);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('chat-adjuntar')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('muestra el aviso del fallo y la lectura sin campo', (
    tester,
  ) async {
    await tester.pumpWidget(_app(Flavor.cliente, campo, aviso: 'Sin red'));
    expect(find.byKey(const ValueKey('chat-fallo')), findsOneWidget);
    await tester.pumpWidget(_app(Flavor.cliente, campo, soloLectura: true));
    expect(find.byKey(const ValueKey('chat-solo-lectura')), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-campo')), findsNothing);
  });

  for (final flavor in Flavor.values) {
    testWidgets(
      'a x2 en 360×640 no desborda y los botones miden 48 o más ($flavor)',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        campo.text = 'Un mensaje bastante largo para ocupar varias líneas';
        await tester.pumpWidget(
          _app(flavor, campo, escala: 2, aviso: 'No se pudo enviar'),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        for (final clave in ['chat-adjuntar', 'chat-enviar']) {
          final tam = tester.getSize(find.byKey(ValueKey(clave)));
          expect(tam.width, greaterThanOrEqualTo(48));
          expect(tam.height, greaterThanOrEqualTo(48));
        }
        expect(find.bySemanticsLabel('Enviar mensaje'), findsOneWidget);
      },
    );
  }

  testWidgets('el campo es una píldora en reposo y no un subrayado', (
    tester,
  ) async {
    await tester.pumpWidget(_app(Flavor.cliente, campo));
    final deco = tester
        .widget<TextField>(find.byKey(const ValueKey('chat-campo')))
        .decoration!;
    expect(deco.enabledBorder, isA<OutlineInputBorder>());
    expect(deco.focusedBorder, isA<OutlineInputBorder>());
    expect(
      tester.getSize(find.byKey(const ValueKey('chat-campo'))).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('crece con varias líneas a x2 sin desbordar', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(Flavor.operador, campo, escala: 2));
    final reposo = tester.getSize(find.byKey(const ValueKey('chat-campo')));
    campo.text = 'uno\ndos\ntres\ncuatro\ncinco\nseis';
    await tester.pump();
    final lleno = tester.getSize(find.byKey(const ValueKey('chat-campo')));
    expect(lleno.height, greaterThan(reposo.height));
    expect(tester.takeException(), isNull);
  });
}
