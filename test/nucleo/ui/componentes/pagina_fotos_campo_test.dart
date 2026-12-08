// La página «todas las fotos»: cuadrícula de miniaturas con el visor, y sus
// estados (carga con esqueleto, vacío, error y sin red con reintento).

import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/galeria_fotos_campo.dart';
import 'package:agroya/nucleo/ui/componentes/pagina_fotos_campo.dart';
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

List<FotoGaleriaCampo> _fotos(int n) => [
  for (var i = 0; i < n; i++)
    FotoGaleriaCampo(
      imagen: (ajuste) => ColoredBox(
        key: ValueKey('original-$i-${ajuste.name}'),
        color: _colores[i % _colores.length],
      ),
      miniatura: (ajuste) => ColoredBox(
        key: ValueKey('miniatura-$i'),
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
  WidgetTester tester, {
  List<FotoGaleriaCampo>? fotos,
  EstadoPaginaFotosCampo estado = EstadoPaginaFotosCampo.listo,
  VoidCallback? onReintentar,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Size tamano = const Size(360, 640),
  double escala = 1,
  double ladoTactil = 56,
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
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: PaginaFotosCampo(
        titulo: 'Fotos del terreno',
        fotos: fotos ?? _fotos(8),
        estado: estado,
        onReintentar: onReintentar,
        ladoTactil: ladoTactil,
      ),
    ),
  );
  await tester.pump();
}

Finder _mini(int i) => find.byKey(ValueKey('pagina-foto-$i'));

void main() {
  setUpAll(_cargarFuentes);

  group('listo', () {
    testWidgets('pinta una miniatura por foto, no el original', (tester) async {
      await _montar(tester, fotos: _fotos(5));
      for (var i = 0; i < 5; i++) {
        expect(_mini(i), findsOneWidget);
        expect(find.byKey(ValueKey('miniatura-$i')), findsOneWidget);
        expect(find.byKey(ValueKey('original-$i-cover')), findsNothing);
      }
      expect(find.text('5 fotos'), findsOneWidget);
    });

    testWidgets('las celdas son cuadradas, tres por fila a 360', (
      tester,
    ) async {
      await _montar(tester, fotos: _fotos(6));
      final a = tester.getSize(_mini(0));
      expect(a.width, a.height);
      expect(tester.getTopLeft(_mini(2)).dy, tester.getTopLeft(_mini(0)).dy);
      expect(
        tester.getTopLeft(_mini(3)).dy,
        greaterThan(tester.getTopLeft(_mini(0)).dy),
      );
    });

    testWidgets('anuncia cada foto como imagen y botón', (tester) async {
      final semantica = tester.ensureSemantics();
      await _montar(tester, fotos: _fotos(3));
      expect(
        tester.getSemantics(_mini(1)),
        isSemantics(
          label: 'Foto 2 de 3 del terreno',
          isImage: true,
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantica.dispose();
    });

    testWidgets('tocar abre el visor en esa foto y se desliza', (tester) async {
      await _montar(tester, fotos: _fotos(5));
      await tester.tap(_mini(3));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsOneWidget);
      expect(find.text('4 de 5'), findsOneWidget);
      expect(find.byKey(const ValueKey('original-3-contain')), findsOneWidget);
      await tester.fling(
        find.byKey(const ValueKey('visor-fotos-paginas')),
        const Offset(300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('3 de 5'), findsOneWidget);
    });

    testWidgets('volver es de 56', (tester) async {
      await _montar(tester, fotos: _fotos(2));
      final volver = find.byTooltip('Volver');
      expect(volver, findsOneWidget);
      expect(tester.getSize(volver).shortestSide, greaterThanOrEqualTo(56));
    });
  });

  group('estados', () {
    testWidgets('carga: esqueleto de la cuadrícula, sin fotos ni botones', (
      tester,
    ) async {
      await _montar(tester, estado: EstadoPaginaFotosCampo.cargando);
      expect(find.byType(GridView), findsOneWidget);
      expect(_mini(0), findsNothing);
      expect(find.text('Reintentar'), findsNothing);
    });

    testWidgets('vacío: orienta y no ofrece reintentar', (tester) async {
      await _montar(tester, fotos: const []);
      expect(find.text('Todavía no hay fotos para mostrar.'), findsOneWidget);
      expect(find.byType(GridView), findsNothing);
    });

    testWidgets('vacío con texto propio', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          home: const PaginaFotosCampo(
            titulo: 'Fotos',
            fotos: [],
            textoVacio: 'El cliente no subió fotos.',
          ),
        ),
      );
      expect(find.text('El cliente no subió fotos.'), findsOneWidget);
    });

    for (final (estado, texto) in [
      (EstadoPaginaFotosCampo.error, 'No pudimos cargar las fotos'),
      (EstadoPaginaFotosCampo.sinRed, 'Sin conexión. Conéctate'),
    ]) {
      testWidgets('${estado.name}: dice qué pasó y reintenta', (tester) async {
        var reintentos = 0;
        await _montar(tester, estado: estado, onReintentar: () => reintentos++);
        expect(find.textContaining(texto), findsOneWidget);
        expect(_mini(0), findsNothing);
        final boton = find.text('Reintentar');
        expect(boton, findsOneWidget);
        await tester.tap(boton);
        expect(reintentos, 1);
      });
    }

    testWidgets('error sin callback no muestra un reintento que no hace nada', (
      tester,
    ) async {
      await _montar(tester, estado: EstadoPaginaFotosCampo.error);
      expect(find.text('Reintentar'), findsNothing);
    });

    testWidgets('con el texto al 200 % no rompe el layout', (tester) async {
      await _montar(tester, escala: 2, fotos: _fotos(7));
      expect(tester.takeException(), isNull);
      await _montar(
        tester,
        escala: 2,
        estado: EstadoPaginaFotosCampo.sinRed,
        onReintentar: () {},
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('goldens (operador: claro y campo oscuro)', () {
    for (final (nombre, modo) in [
      ('claro', ModoVisualCampo.claro),
      ('oscuro', ModoVisualCampo.oscuro),
    ]) {
      for (final ancho in [360.0, 412.0]) {
        testWidgets('cuadrícula $nombre ${ancho.toInt()}', (tester) async {
          await _montar(tester, modo: modo, tamano: Size(ancho, 760));
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/pagina_fotos_${nombre}_${ancho.toInt()}.png',
            ),
          );
        }, skip: _saltarGolden != null);
      }

      testWidgets('sin red $nombre 360', (tester) async {
        await _montar(
          tester,
          modo: modo,
          estado: EstadoPaginaFotosCampo.sinRed,
          onReintentar: () {},
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/pagina_fotos_sin_red_${nombre}_360.png'),
        );
      }, skip: _saltarGolden != null);
    }
  });
}
