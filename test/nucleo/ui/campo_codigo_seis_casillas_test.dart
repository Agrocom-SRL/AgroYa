// Molécula «código en seis casillas»: escribir, pegar, borrar, semántica y
// goldens en claro y oscuro, a 360x640 y 412x915, y con texto al 200 %.
// Regenerar solo estos:
//   flutter test --update-goldens test/nucleo/ui/campo_codigo_seis_casillas_test.dart
//
// Los goldens solo corren en macOS: el render de texto difiere en Linux (CI).

import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/campo_codigo_seis_casillas.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _cargarFuentes() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> f(String familia, String ruta) async {
    final c = FontLoader(familia)..addFont(rootBundle.load(ruta));
    await c.load();
  }

  await f('Manrope', 'assets/fonts/Manrope.ttf');
  await f('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
}

void main() {
  setUpAll(_cargarFuentes);

  late TextEditingController controlador;
  late List<String> cambios;
  late List<String> completos;

  setUp(() {
    controlador = TextEditingController();
    cambios = [];
    completos = [];
  });

  tearDown(() => controlador.dispose());

  Future<void> montar(
    WidgetTester tester, {
    Size tamano = const Size(360, 640),
    bool oscuro = false,
    double escala = 1,
    bool enabled = true,
    String? error,
    Flavor flavor = Flavor.cliente,
  }) async {
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = escala;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: oscuro ? ModoVisualCampo.oscuro : ModoVisualCampo.claro,
          flavor: flavor,
        ),
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.topCenter,
                child: CampoCodigoSeisCasillas(
                  key: const Key('codigo'),
                  controller: controlador,
                  enabled: enabled,
                  errorTexto: error,
                  onChanged: cambios.add,
                  onCompleto: completos.add,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder digito(String d) => find.descendant(
    of: find.byType(AnimatedContainer),
    matching: find.text(d),
  );

  Finder oculto() => find.byKey(const Key('campo-codigo-oculto'));

  Future<void> teclear(WidgetTester tester, String texto) async {
    await tester.showKeyboard(oculto());
    tester.testTextInput.enterText(texto);
    await tester.pump();
  }

  testWidgets('escribir un dígito lo muestra y avanza a la casilla siguiente', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '4');
    expect(controlador.text, '4');
    expect(digito('4'), findsOneWidget);
    expect(controlador.selection.baseOffset, 1);
    await teclear(tester, '47');
    expect(controlador.selection.baseOffset, 2);
    expect(cambios, ['4', '47']);
    expect(completos, isEmpty);
  });

  testWidgets('la sexta casilla avisa el código completo una sola vez', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '12345');
    await teclear(tester, '123456');
    expect(completos, ['123456']);
    await teclear(tester, '12345');
    await teclear(tester, '123456');
    expect(completos, ['123456', '123456']);
  });

  testWidgets('pegar el código completo llena las seis casillas', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, 'Tu código de AgroYa es 123 456');
    expect(controlador.text, '123456');
    for (final d in '123456'.split('')) {
      expect(digito(d), findsOneWidget);
    }
    expect(completos, ['123456']);
  });

  testWidgets('ignora letras y símbolos', (tester) async {
    await montar(tester);
    await teclear(tester, 'a1-b2');
    expect(controlador.text, '12');
  });

  testWidgets('retroceso con la casilla vacía borra el dígito anterior', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '123');
    // El foco está en la cuarta casilla, vacía.
    expect(controlador.selection.baseOffset, 3);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(controlador.text, '12');
    expect(controlador.selection.baseOffset, 2);
  });

  testWidgets('la tecla Supr borra el dígito de la casilla seleccionada', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '123456');
    await tester.tap(find.byKey(const Key('codigo')));
    await tester.tapAt(
      tester.getCenter(find.bySemanticsLabel('Dígito 2 de 6')),
    );
    await tester.pump();
    expect(controlador.selection.start, 1);
    expect(controlador.selection.end, 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();
    expect(controlador.text, '13456');
  });

  testWidgets('tocar una casilla con dígito lo selecciona para reemplazarlo', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '123456');
    await tester.tapAt(
      tester.getCenter(find.bySemanticsLabel('Dígito 3 de 6')),
    );
    await tester.pump();
    tester.testTextInput.enterText('129456');
    await tester.pump();
    expect(controlador.text, '129456');
  });

  testWidgets('con el teclado cerrado y el foco puesto, un toque lo reabre', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '12');
    tester.testTextInput.hide();
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tapAt(
      tester.getCenter(find.bySemanticsLabel('Dígito 3 de 6')),
    );
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('al volver a habilitarse recupera foco y teclado', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '123456');
    await montar(tester, enabled: false);
    // `montar` reemplaza el árbol: se monta habilitado y se deshabilita.
    final habilitado = ValueNotifier(true);
    addTearDown(habilitado.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: habilitado,
            builder: (_, si, _) =>
                CampoCodigoSeisCasillas(controller: controlador, enabled: si),
          ),
        ),
      ),
    );
    await teclear(tester, '123456');
    habilitado.value = false;
    await tester.pumpAndSettle();
    tester.testTextInput.hide();
    habilitado.value = true;
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(controlador.text, '123456');
    expect(controlador.selection.start, 5);
  });

  Future<void> tocar(WidgetTester tester, int casilla) async {
    await tester.tapAt(
      tester.getCenter(find.bySemanticsLabel('Dígito $casilla de 6')),
    );
    await tester.pump();
  }

  /// El teclado sustituye la selección del campo oculto por [texto].
  Future<void> pulsar(WidgetTester tester, String texto) async {
    final v = tester
        .state<EditableTextState>(find.byType(EditableText))
        .textEditingValue;
    final s = v.selection;
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: v.text.replaceRange(s.start, s.end, texto),
        selection: TextSelection.collapsed(offset: s.start + texto.length),
      ),
    );
    await tester.pump();
  }

  testWidgets('escribir sobre una casilla cambia solo ese dígito y avanza', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '123456');
    await tocar(tester, 3);
    await pulsar(tester, '9');
    expect(controlador.text, '129456');
    expect(controlador.selection.start, 3);
    // El mismo dígito también avanza.
    await pulsar(tester, '4');
    expect(controlador.text, '129456');
    expect(controlador.selection.start, 4);
  });

  testWidgets('retroceso en el medio vacía solo esa casilla', (tester) async {
    await montar(tester);
    await teclear(tester, '123456');
    completos.clear();
    await tocar(tester, 3);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(controlador.text, '12456');
    expect(digito('3'), findsNothing);
    // Los demás no se corren: el 4 sigue en la cuarta casilla.
    expect(
      tester.getCenter(digito('4')).dx,
      tester.getCenter(find.bySemanticsLabel('Dígito 4 de 6')).dx,
    );
    expect(completos, isEmpty);
    await pulsar(tester, '7');
    expect(controlador.text, '127456');
    expect(completos, ['127456']);
  });

  testWidgets('retroceso en un hueco pasa a la casilla anterior', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '123456');
    await tocar(tester, 3);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(controlador.text, '1456');
    await pulsar(tester, '8');
    expect(controlador.text, '18456');
  });

  testWidgets('pegar sobre una casilla llena las seis', (tester) async {
    await montar(tester);
    await teclear(tester, '123456');
    await tocar(tester, 3);
    await pulsar(tester, '987 654');
    expect(controlador.text, '987654');
  });

  testWidgets('vaciar el código desde la pantalla limpia las casillas', (
    tester,
  ) async {
    await montar(tester);
    await teclear(tester, '123456');
    controlador.clear();
    await tester.pump();
    expect(digito('1'), findsNothing);
    await teclear(tester, '5');
    expect(controlador.text, '5');
  });

  testWidgets('deshabilitada no responde a toques', (tester) async {
    await montar(tester, enabled: false);
    await tester.tap(find.bySemanticsLabel('Dígito 1 de 6'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('semántica: una etiqueta por casilla y el código completo', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await montar(tester);
    await teclear(tester, '123456');
    for (var i = 1; i <= 6; i++) {
      expect(find.bySemanticsLabel('Dígito $i de 6'), findsOneWidget);
    }
    expect(
      tester.getSemantics(find.byKey(const Key('codigo'))).value,
      '1 2 3 4 5 6',
    );
    handle.dispose();
  });

  testWidgets('el error del servidor se muestra debajo de las casillas', (
    tester,
  ) async {
    await montar(tester, error: 'Código incorrecto');
    expect(find.text('Código incorrecto'), findsOneWidget);
  });

  testWidgets('objetivo táctil: 48 dp en el cliente y 56 dp en el operador', (
    tester,
  ) async {
    await montar(tester);
    final cliente = tester.getSize(find.bySemanticsLabel('Dígito 1 de 6'));
    expect(cliente.height, greaterThanOrEqualTo(48));
    expect(cliente.width, greaterThanOrEqualTo(48));
    await montar(tester, flavor: Flavor.operador);
    final operador = tester.getSize(find.bySemanticsLabel('Dígito 1 de 6'));
    expect(operador.height, greaterThanOrEqualTo(56));
  });

  testWidgets('texto al 200 % a ancho chico no desborda', (tester) async {
    await montar(tester, escala: 2);
    await teclear(tester, '123456');
    expect(tester.takeException(), isNull);
  });

  group('goldens', () {
    const tamanos = {'360': Size(360, 640), '412': Size(412, 915)};
    for (final oscuro in [false, true]) {
      for (final t in tamanos.entries) {
        for (final escala in [1.0, 2.0]) {
          final modo = oscuro ? 'oscuro' : 'claro';
          final sufijo = '${modo}_${t.key}_x${escala.toInt()}';
          for (final estado in ['vacio', 'parcial', 'error', 'bloqueado']) {
            testWidgets('$estado $sufijo', (tester) async {
              await montar(
                tester,
                tamano: t.value,
                oscuro: oscuro,
                escala: escala,
                enabled: estado != 'bloqueado',
                error: estado == 'error' ? 'El código no es correcto' : null,
              );
              if (estado == 'bloqueado') {
                controlador.text = '482913';
              } else if (estado != 'vacio') {
                await teclear(tester, estado == 'parcial' ? '482' : '482913');
              }
              await tester.pumpAndSettle();
              await expectLater(
                find.byType(Scaffold),
                matchesGoldenFile(
                  'goldens/codigo_seis_casillas_${estado}_$sufijo.png',
                ),
              );
            }, skip: !Platform.isMacOS);
          }
        }
      }
    }
  });
}
