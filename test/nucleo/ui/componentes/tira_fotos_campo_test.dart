// La tira de fotos: miniaturas en fila con desplazamiento horizontal, que
// pintan la miniatura (no el original), anuncian cada foto y abren el visor
// en la foto tocada.

import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/galeria_fotos_campo.dart';
import 'package:agroya/nucleo/ui/componentes/tira_fotos_campo.dart';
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
];

List<FotoGaleriaCampo> _fotos(int n, {bool conMiniatura = true}) => [
  for (var i = 0; i < n; i++)
    FotoGaleriaCampo(
      imagen: (ajuste) => ColoredBox(
        key: ValueKey('original-$i-${ajuste.name}'),
        color: _colores[i % _colores.length],
      ),
      miniatura: conMiniatura
          ? (ajuste) => ColoredBox(
              key: ValueKey('miniatura-$i'),
              color: _colores[i % _colores.length],
            )
          : null,
      descripcion: 'Foto ${i + 1} de $n del dron',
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
  List<FotoGaleriaCampo> fotos, {
  Size tamano = const Size(360, 640),
  double escala = 1,
  bool reducirMovimiento = true,
  double lado = 88,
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
      theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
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
              child: TiraFotosCampo(fotos: fotos, lado: lado),
            ),
          ),
        ),
      ),
    ),
  );
}

Finder _mini(int i) => find.byKey(ValueKey('tira-foto-$i'));

void main() {
  setUpAll(_cargarFuentes);

  group('tira', () {
    testWidgets('sin fotos no pinta nada', (tester) async {
      await _montar(tester, const []);
      expect(find.byType(ListView), findsNothing);
    });

    testWidgets('pinta la miniatura y no el original', (tester) async {
      await _montar(tester, _fotos(3));
      expect(find.byKey(const ValueKey('miniatura-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('original-0-cover')), findsNothing);
    });

    testWidgets('sin miniatura usa la imagen común', (tester) async {
      await _montar(tester, _fotos(2, conMiniatura: false));
      expect(find.byKey(const ValueKey('original-0-cover')), findsOneWidget);
    });

    testWidgets('las miniaturas son cuadradas y de al menos 56', (
      tester,
    ) async {
      await _montar(tester, _fotos(3));
      final tam = tester.getSize(_mini(0));
      expect(tam.width, tam.height);
      expect(tam.width, greaterThanOrEqualTo(56));
    });

    test('un lado menor a 56 no se admite', () {
      expect(
        () => TiraFotosCampo(fotos: const [], lado: 40),
        throwsAssertionError,
      );
    });

    testWidgets('se desplaza en horizontal cuando no caben', (tester) async {
      await _montar(tester, _fotos(8));
      expect(_mini(7), findsNothing);
      await tester.drag(
        find.byKey(const ValueKey('tira-foto-lista')),
        const Offset(-900, 0),
      );
      await tester.pumpAndSettle();
      expect(_mini(7), findsOneWidget);
    });

    testWidgets('anuncia la tira y cada foto como botón', (tester) async {
      final semantica = tester.ensureSemantics();
      await _montar(tester, _fotos(3));
      expect(
        find.bySemanticsLabel(RegExp('Fotos, 3. Desliza para ver más')),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(_mini(1)),
        isSemantics(
          label: 'Foto 2 de 3 del dron',
          isImage: true,
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantica.dispose();
    });
  });

  group('visor', () {
    testWidgets('tocar una miniatura abre el visor en esa foto', (
      tester,
    ) async {
      await _montar(tester, _fotos(4));
      await tester.tap(_mini(2));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsOneWidget);
      expect(find.text('3 de 4'), findsOneWidget);
      // El visor pide el original.
      expect(find.byKey(const ValueKey('original-2-contain')), findsOneWidget);
    });

    testWidgets('deslizar en el visor cambia de foto y ✕ lo cierra', (
      tester,
    ) async {
      await _montar(tester, _fotos(4));
      await tester.tap(_mini(0));
      await tester.pumpAndSettle();
      await tester.fling(
        find.byKey(const ValueKey('visor-fotos-paginas')),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('2 de 4'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('visor-fotos-cerrar')));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsNothing);
    });

    testWidgets('con reducir movimiento el visor aparece sin transición', (
      tester,
    ) async {
      await _montar(tester, _fotos(2));
      await tester.tap(_mini(0));
      await tester.pump();
      expect(find.byType(VisorFotosCampo), findsOneWidget);
    });
  });

  group('goldens (cliente, claro)', () {
    for (final ancho in [360.0, 412.0]) {
      testWidgets('tira de 6 fotos a ${ancho.toInt()}', (tester) async {
        await _montar(tester, _fotos(6), tamano: Size(ancho, 200));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/tira_fotos_claro_${ancho.toInt()}.png'),
        );
      }, skip: _saltarGolden != null);
    }

    testWidgets('tira con el texto al 200 %', (tester) async {
      await _montar(tester, _fotos(6), escala: 2, tamano: const Size(360, 200));
      expect(tester.takeException(), isNull);
    });
  });
}
