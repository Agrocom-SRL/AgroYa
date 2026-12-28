// La galería de fotos en mosaico y su visor a pantalla completa: cuántas
// celdas pinta según el número de fotos, el «+N», que un toque abra el visor
// en la foto tocada y que ahí se pueda deslizar, ver el contador y cerrar.

import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/colores_campo.dart';
import 'package:agroya/nucleo/ui/componentes/galeria_fotos_campo.dart';
import 'package:agroya/nucleo/ui/componentes/visor_fotos_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final String? _saltarGolden = Platform.isMacOS
    ? null
    : 'golden de referencia generado en macOS';

const _colores = [
  Color(0xFF347A36),
  Color(0xFFB8860B),
  Color(0xFF3B6EA5),
  Color(0xFF8B4A4A),
  Color(0xFF6B5B95),
  Color(0xFF2E8B8B),
  Color(0xFF7A7A2E),
];

List<FotoGaleriaCampo> _fotos(int n) => [
  for (var i = 0; i < n; i++)
    FotoGaleriaCampo(
      imagen: (ajuste) => ColoredBox(
        key: ValueKey('imagen-$i-${ajuste.name}'),
        color: _colores[i % _colores.length],
      ),
      descripcion: 'Foto ${i + 1} de $n del terreno',
    ),
];

Future<void> _cargarFuentes() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> fuente(String familia, String ruta) async {
    final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
    await cargador.load();
  }

  await fuente('Manrope', 'assets/fonts/Manrope.ttf');
  await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
}

Future<void> _montar(
  WidgetTester tester,
  int n, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Size tamano = const Size(360, 640),
  double escala = 1,
  bool reducirMovimiento = true,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      debugShowCheckedModeBanner: false,
      theme: AgrocomThemeCampo.construir(modo: modo),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(escala),
          disableAnimations: reducirMovimiento,
        ),
        child: child!,
      ),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.topCenter,
              child: GaleriaFotosCampo(fotos: _fotos(n)),
            ),
          ),
        ),
      ),
    ),
  );
}

Finder _celda(int i) => find.byKey(ValueKey('galeria-foto-$i'));

void main() {
  setUpAll(_cargarFuentes);

  group('mosaico', () {
    for (final n in [1, 2, 3, 4, 5]) {
      testWidgets('con $n foto${n == 1 ? '' : 's'} pinta $n celdas', (
        tester,
      ) async {
        await _montar(tester, n);
        for (var i = 0; i < n; i++) {
          expect(_celda(i), findsOneWidget, reason: 'celda $i');
        }
        expect(_celda(n), findsNothing);
        expect(find.textContaining('+'), findsNothing);
      });
    }

    testWidgets('sin fotos no pinta nada', (tester) async {
      await _montar(tester, 0);
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('la primera foto es la más grande', (tester) async {
      await _montar(tester, 5);
      final grande = tester.getSize(_celda(0));
      for (var i = 1; i < 5; i++) {
        final chica = tester.getSize(_celda(i));
        expect(
          grande.width * grande.height,
          greaterThan(chica.width * chica.height),
        );
      }
    });

    testWidgets('con más de cinco fotos la última celda lleva «+N»', (
      tester,
    ) async {
      await _montar(tester, 8);
      expect(_celda(4), findsOneWidget);
      expect(_celda(5), findsNothing);
      expect(find.text('+3'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Ver 3 fotos más')), findsOneWidget);
    });

    testWidgets('cada celda anuncia su foto y que se puede abrir', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await _montar(tester, 3);
      expect(
        tester.getSemantics(_celda(1)),
        isSemantics(
          label: 'Foto 2 de 3 del terreno',
          isImage: true,
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantica.dispose();
    });
  });

  group('visor', () {
    testWidgets('un toque abre el visor en la foto tocada', (tester) async {
      await _montar(tester, 5);
      await tester.tap(_celda(2));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsOneWidget);
      expect(find.text('3 de 5'), findsOneWidget);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor,
        ColoresCampo.visorFoto,
      );
    });

    testWidgets('con una sola foto no hay contador y el lector conserva su '
        'descripción', (tester) async {
      final semantica = tester.ensureSemantics();
      await _montar(tester, 1);
      await tester.tap(_celda(0));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsOneWidget);
      expect(find.byKey(const ValueKey('visor-fotos-contador')), findsNothing);
      expect(find.text('1 de 1'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(VisorFotosCampo),
          matching: find.bySemanticsLabel(_fotos(1).single.descripcion),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Cerrar las fotos'));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsNothing);
      semantica.dispose();
    });

    testWidgets('la foto «+N» abre el visor en la quinta', (tester) async {
      await _montar(tester, 8);
      await tester.tap(_celda(4));
      await tester.pumpAndSettle();
      expect(find.text('5 de 8'), findsOneWidget);
    });

    testWidgets('deslizar cambia de foto y el contador la sigue', (
      tester,
    ) async {
      await _montar(tester, 4);
      await tester.tap(_celda(0));
      await tester.pumpAndSettle();
      expect(find.text('1 de 4'), findsOneWidget);
      await tester.fling(
        find.byKey(const ValueKey('visor-fotos-paginas')),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('2 de 4'), findsOneWidget);
      await tester.fling(
        find.byKey(const ValueKey('visor-fotos-paginas')),
        const Offset(300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('1 de 4'), findsOneWidget);
    });

    testWidgets('la foto se muestra entera (contain) en el visor', (
      tester,
    ) async {
      await _montar(tester, 3);
      await tester.tap(_celda(1));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('imagen-1-contain')), findsOneWidget);
      expect(find.byKey(const ValueKey('imagen-1-cover')), findsNothing);
    });

    testWidgets('la ✕ cierra el visor y deja la galería', (tester) async {
      await _montar(tester, 3);
      await tester.tap(_celda(0));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Cerrar las fotos'));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsNothing);
      expect(_celda(0), findsOneWidget);
    });

    testWidgets('arrastrar hacia abajo cierra el visor', (tester) async {
      await _montar(tester, 3);
      await tester.tap(_celda(0));
      await tester.pumpAndSettle();
      await tester.fling(
        find.byKey(const ValueKey('visor-fotos-paginas')),
        const Offset(0, 500),
        1500,
      );
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsNothing);
    });

    testWidgets('pellizcar acerca la foto y con zoom no se cierra al bajar', (
      tester,
    ) async {
      await _montar(tester, 2);
      await tester.tap(_celda(0));
      await tester.pumpAndSettle();
      final centro = tester.getCenter(find.byType(InteractiveViewer).first);
      final a = await tester.startGesture(centro - const Offset(20, 0));
      final b = await tester.startGesture(centro + const Offset(20, 0));
      await a.moveBy(const Offset(-60, 0));
      await b.moveBy(const Offset(60, 0));
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      final visor = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer).first,
      );
      expect(
        visor.transformationController!.value.getMaxScaleOnAxis(),
        greaterThan(1.5),
      );
      // Con zoom, un arrastre vertical mueve la foto y no cierra el visor.
      await tester.drag(
        find.byKey(const ValueKey('visor-fotos-paginas')),
        const Offset(0, 300),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsOneWidget);
    });

    testWidgets('doble toque alterna el zoom', (tester) async {
      await _montar(tester, 2);
      await tester.tap(_celda(0));
      await tester.pumpAndSettle();
      final foto = find.byKey(const ValueKey('imagen-0-contain'));
      Future<void> dobleToque() async {
        await tester.tap(foto);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(foto);
        await tester.pumpAndSettle();
      }

      double escala() => tester
          .widget<InteractiveViewer>(find.byType(InteractiveViewer).first)
          .transformationController!
          .value
          .getMaxScaleOnAxis();
      await dobleToque();
      expect(escala(), greaterThan(2));
      await dobleToque();
      expect(escala(), 1);
    });

    testWidgets('anuncia cada foto y sus botones con etiqueta', (tester) async {
      final semantica = tester.ensureSemantics();
      await _montar(tester, 3);
      await tester.tap(_celda(1));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Foto 2 de 3 del terreno'), findsWidgets);
      expect(find.bySemanticsLabel('Cerrar las fotos'), findsOneWidget);
      expect(find.bySemanticsLabel('2 de 3'), findsOneWidget);
      semantica.dispose();
    });

    testWidgets('el área táctil de cerrar mide 48 o más', (tester) async {
      await _montar(tester, 2);
      await tester.tap(_celda(0));
      await tester.pumpAndSettle();
      final tam = tester.getSize(
        find.byKey(const ValueKey('visor-fotos-cerrar')),
      );
      expect(tam.width, greaterThanOrEqualTo(48));
      expect(tam.height, greaterThanOrEqualTo(48));
    });

    testWidgets(
      'con movimiento normal la transición Hero dura menos de 250 ms',
      (tester) async {
        await _montar(tester, 3, reducirMovimiento: false);
        await tester.tap(_celda(0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(VisorFotosCampo), findsOneWidget);
        expect(find.text('1 de 3'), findsOneWidget);
        expect(tester.hasRunningAnimations, isFalse);
      },
    );
  });

  group('texto al 200 % y modos', () {
    testWidgets('el contador y el «+N» no rompen el layout al 200 %', (
      tester,
    ) async {
      await _montar(tester, 8, escala: 2);
      expect(tester.takeException(), isNull);
      await tester.tap(_celda(4));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('5 de 8'), findsOneWidget);
    });
  });

  group('goldens', () {
    for (final (nombre, modo) in [
      ('claro', ModoVisualCampo.claro),
      ('oscuro', ModoVisualCampo.oscuro),
    ]) {
      testWidgets('mosaico de 7 fotos en $nombre', (tester) async {
        await _montar(tester, 7, modo: modo);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/galeria_fotos_mosaico_${nombre}_360.png'),
        );
      }, skip: _saltarGolden != null);

      testWidgets('visor en $nombre', (tester) async {
        await _montar(tester, 5, modo: modo);
        await tester.tap(_celda(1));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/galeria_fotos_visor_${nombre}_360.png'),
        );
      }, skip: _saltarGolden != null);
    }

    testWidgets('mosaico de 3 fotos con el texto al 200 %', (tester) async {
      await _montar(tester, 3, escala: 2);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/galeria_fotos_mosaico_3_texto200.png'),
      );
    }, skip: _saltarGolden != null);
  });
}
