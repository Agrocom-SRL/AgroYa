import 'dart:async';

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/controles_mapa_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _alto = 800.0;

final _lista = find.byKey(const ValueKey('mapa-con-hoja-lista'));
final _asa = find.byKey(const ValueKey('mapa-con-hoja-asa'));
final _ampliar = find.byKey(const ValueKey('mapa-con-hoja-ampliar'));
final _alternar = find.byKey(const ValueKey('mapa-con-hoja-alternar'));

/// Fracción del alto que ocupa la hoja.
double _fraccion(WidgetTester tester) =>
    1 - tester.getTopLeft(_lista).dy / _alto;

Future<void> _montar(
  WidgetTester tester, {
  ControladorMapaConHojaCampo? controlador,
  bool reducido = false,
  VoidCallback? alCerrar,
  int filas = 3,
  bool ampliable = false,
}) async {
  tester.view.physicalSize = const Size(400, _alto);
  tester.view.devicePixelRatio = 1;
  if (reducido) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  }
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Scaffold(
        body: MapaConHojaCampo(
          controlador: controlador,
          titulo: 'Propiedades',
          alCerrar: alCerrar,
          compacto: ampliable,
          ampliable: ampliable,
          mapa: const ColoredBox(key: ValueKey('mapa'), color: Colors.green),
          hoja: [
            for (var i = 0; i < filas; i++)
              SizedBox(
                key: ValueKey('fila-$i'),
                height: 120,
                child: Text('Fila $i'),
              ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('abre a media pantalla con el mapa visible arriba', (
    tester,
  ) async {
    await _montar(tester);
    expect(_fraccion(tester), closeTo(0.5, 0.01));
    expect(find.text('Propiedades'), findsOneWidget);
    // El mapa ocupa lo que la hoja deja libre (más el radio, bajo la hoja).
    final mapa = tester.getRect(find.byKey(const ValueKey('mapa')));
    expect(mapa.top, 0);
    expect(mapa.bottom, closeTo(_alto / 2 + 32, 1));
    final asa = tester.getSemantics(_asa);
    expect(asa.value, 'A media pantalla');
    expect(asa.label, contains('Arrastra para cambiar el alto'));
  });

  testWidgets('el botón del encabezado la lleva a completa y de vuelta', (
    tester,
  ) async {
    await _montar(tester);
    expect(find.byTooltip('Ver a pantalla completa'), findsOneWidget);
    await tester.tap(_alternar);
    await tester.pumpAndSettle();
    expect(_fraccion(tester), closeTo(1, 0.01));
    expect(tester.getSemantics(_asa).value, 'A pantalla completa');
    expect(find.byTooltip('Ver el mapa'), findsOneWidget);

    await tester.tap(_alternar);
    await tester.pumpAndSettle();
    expect(_fraccion(tester), closeTo(0.5, 0.01));
    expect(tester.getSemantics(_asa).value, 'A media pantalla');
  });

  testWidgets('el asa sube y baja con las acciones del lector de pantalla', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester);
    final asa = find.semantics.byLabel(RegExp('Arrastra para cambiar'));

    tester.semantics.increase(asa);
    await tester.pumpAndSettle();
    expect(_fraccion(tester), closeTo(1, 0.01));

    tester.semantics.decrease(asa);
    await tester.pumpAndSettle();
    expect(_fraccion(tester), closeTo(0.5, 0.01));

    // Debajo de media queda la mínima: el asa y el encabezado.
    tester.semantics.decrease(asa);
    await tester.pumpAndSettle();
    expect(_fraccion(tester), lessThan(0.2));
    expect(tester.getSemantics(_asa).value, 'Contraída');
    expect(find.text('Propiedades'), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('arrastrar la suelta en la altura más cercana', (tester) async {
    await _montar(tester);
    await tester.drag(find.text('Propiedades'), const Offset(0, -330));
    await tester.pumpAndSettle();
    expect(_fraccion(tester), closeTo(1, 0.01));
    await tester.drag(find.text('Propiedades'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(_fraccion(tester), closeTo(0.5, 0.01));
  });

  testWidgets('con reducir movimiento el cambio es un salto', (tester) async {
    await _montar(tester, reducido: true);
    await tester.tap(_alternar);
    await tester.pump();
    await tester.pump();
    expect(_fraccion(tester), closeTo(1, 0.01));
  });

  testWidgets('sin reducir movimiento el cambio se anima', (tester) async {
    await _montar(tester);
    await tester.tap(_alternar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final mitad = _fraccion(tester);
    expect(mitad, greaterThan(0.5));
    expect(mitad, lessThan(0.99));
    await tester.pumpAndSettle();
    expect(_fraccion(tester), closeTo(1, 0.01));
  });

  testWidgets('el controlador la mueve y desplaza hasta un elemento', (
    tester,
  ) async {
    final controlador = ControladorMapaConHojaCampo();
    addTearDown(controlador.dispose);
    final clave = GlobalKey();
    tester.view.physicalSize = const Size(400, _alto);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          body: MapaConHojaCampo(
            controlador: controlador,
            titulo: 'Propiedades',
            mapa: const SizedBox.expand(),
            hoja: [
              for (var i = 0; i < 12; i++)
                SizedBox(
                  key: i == 10 ? clave : null,
                  height: 120,
                  child: Text('Fila $i'),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Los futuros de la hoja avanzan con los cuadros: no se esperan antes
    // de bombearlos.
    final bajar = controlador.irA(PosicionHojaCampo.minima);
    await tester.pumpAndSettle();
    await bajar;
    expect(controlador.posicion, PosicionHojaCampo.minima);

    final hecho = controlador.mostrar(clave);
    await tester.pumpAndSettle();
    await hecho;
    expect(controlador.posicion, PosicionHojaCampo.media);
    final fila = tester.getRect(find.text('Fila 10'));
    expect(fila.top, greaterThan(_alto / 2));
    expect(fila.bottom, lessThan(_alto));
  });

  testWidgets('con alCerrar pone «Cerrar el mapa»', (tester) async {
    var cerrado = false;
    await _montar(tester, alCerrar: () => cerrado = true);
    await tester.tap(find.byTooltip('Cerrar el mapa'));
    expect(cerrado, isTrue);
  });

  testWidgets('abrir la apila a pantalla completa y cerrar vuelve', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => MapaConHojaCampo.abrir<void>(
              context,
              (context) => MapaConHojaCampo(
                titulo: 'Propiedades',
                alCerrar: () => Navigator.of(context).maybePop(),
                mapa: const SizedBox.expand(),
                hoja: const [Text('Contenido')],
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Contenido'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar el mapa'));
    await tester.pumpAndSettle();
    expect(find.text('Contenido'), findsNothing);
  });
  testWidgets('trae acercar y alejar y, con buscador, lo pone arriba', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, _alto);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          body: MapaConHojaCampo(
            titulo: 'Ubica',
            alCerrar: () {},
            buscador: const SizedBox(key: ValueKey('buscador'), height: 48),
            mapa: const ColoredBox(color: Colors.green),
            hoja: const [Text('Formulario')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final acercar = find.byKey(const ValueKey('mapa-acercar'));
    expect(acercar, findsOneWidget);
    expect(find.byKey(const ValueKey('mapa-alejar')), findsOneWidget);
    final cerrar = tester.getRect(
      find.byKey(const ValueKey('mapa-con-hoja-cerrar')),
    );
    final buscador = tester.getRect(find.byKey(const ValueKey('buscador')));
    // El buscador junto a «Cerrar el mapa»; el zoom, debajo, a la derecha.
    expect(buscador.left, greaterThan(cerrar.right));
    expect(buscador.right, closeTo(400 - 16, 0.5));
    expect(tester.getRect(acercar).top, greaterThan(buscador.bottom));
    expect(tester.getRect(acercar).right, closeTo(400 - 16, 0.5));
  });

  testWidgets('sin zoom si se pide', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: const Scaffold(
          body: MapaConHojaCampo(
            titulo: 'Mapa',
            conZoom: false,
            mapa: ColoredBox(color: Colors.green),
            hoja: [Text('x')],
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('mapa-acercar')), findsNothing);
  });

  testWidgets('compacto: cápsula translúcida sin zoom y la hoja baja a la '
      'mínima al arrastrarla', (tester) async {
    tester.view.physicalSize = const Size(400, _alto);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controlador = ControladorMapaConHojaCampo();
    addTearDown(controlador.dispose);
    var tocada = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          body: MapaConHojaCampo(
            controlador: controlador,
            compacto: true,
            titulo: 'Propiedades',
            grupo: [
              AccionMapaCampo(
                clave: const ValueKey('accion'),
                icono: Icons.open_in_full_rounded,
                tooltip: 'Ver el mapa en pantalla completa',
                onPressed: () => tocada++,
              ),
            ],
            mapa: const ColoredBox(color: Colors.green),
            hoja: const [SizedBox(height: 600, child: Text('Fila'))],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SuperficieFlotanteCampo), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNWidgets(2));
    expect(find.byKey(const ValueKey('mapa-acercar')), findsNothing);
    expect(controlador.mapa, isNotNull);
    await tester.tap(find.byKey(const ValueKey('accion')));
    expect(tocada, 1);

    await tester.drag(_asa, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(controlador.posicion, PosicionHojaCampo.minima);
    expect(tester.getSemantics(_asa).value, 'Contraída');
    expect(_alto - tester.getTopLeft(_asa).dy, inInclusiveRange(80, 100));
  });

  group('ampliar el mapa', () {
    testWidgets('baja la hoja al mínimo y reducir la devuelve', (tester) async {
      final c = ControladorMapaConHojaCampo();
      addTearDown(c.dispose);
      await _montar(tester, ampliable: true, controlador: c);
      expect(find.byTooltip('Ampliar mapa'), findsOneWidget);
      expect(_fraccion(tester), closeTo(0.5, 0.01));

      await tester.tap(_ampliar);
      await tester.pumpAndSettle();
      expect(_fraccion(tester), lessThan(0.2));
      expect(c.ampliado, isTrue);
      expect(find.byTooltip('Reducir mapa'), findsOneWidget);
      expect(find.byTooltip('Ampliar mapa'), findsNothing);
      expect(find.text('Propiedades'), findsOneWidget);

      await tester.tap(_ampliar);
      await tester.pumpAndSettle();
      expect(_fraccion(tester), closeTo(0.5, 0.01));
      expect(c.ampliado, isFalse);
      expect(find.byTooltip('Ampliar mapa'), findsOneWidget);
    });

    testWidgets('devuelve la altura que tenía (completa)', (tester) async {
      final c = ControladorMapaConHojaCampo();
      addTearDown(c.dispose);
      await _montar(tester, ampliable: true, controlador: c);
      await tester.tap(_alternar);
      await tester.pumpAndSettle();
      expect(_fraccion(tester), closeTo(1, 0.01));
      unawaited(c.alternarAmpliado());
      await tester.pumpAndSettle();
      expect(_fraccion(tester), lessThan(0.2));
      expect(c.ampliado, isTrue);
      unawaited(c.alternarAmpliado());
      await tester.pumpAndSettle();
      expect(_fraccion(tester), closeTo(1, 0.01));
      expect(c.ampliado, isFalse);
    });

    testWidgets('subir la hoja con el dedo saca al mapa del modo ampliado', (
      tester,
    ) async {
      final c = ControladorMapaConHojaCampo();
      addTearDown(c.dispose);
      await _montar(tester, ampliable: true, controlador: c);
      await tester.tap(_ampliar);
      await tester.pumpAndSettle();
      expect(c.ampliado, isTrue);

      await tester.drag(find.text('Propiedades'), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(_fraccion(tester), greaterThan(0.3));
      expect(c.ampliado, isFalse);
      expect(find.byTooltip('Ampliar mapa'), findsOneWidget);
    });

    testWidgets('con reducir movimiento es un salto', (tester) async {
      await _montar(tester, ampliable: true, reducido: true);
      await tester.tap(_ampliar);
      await tester.pump();
      expect(_fraccion(tester), lessThan(0.2));
      expect(find.byTooltip('Reducir mapa'), findsOneWidget);
    });
  });
}
