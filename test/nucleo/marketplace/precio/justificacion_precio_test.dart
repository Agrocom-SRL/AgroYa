import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/precio/justificacion_precio.dart';
import 'package:agroya/nucleo/marketplace/precio/presentation/campo_justificacion_precio.dart';
import 'package:agroya/cliente/comun/presentation/total_solo_lectura.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: hijo),
  ),
);

void main() {
  group('JustificacionPrecio.normalizar', () {
    test('un texto vacío o en blanco no se envía', () {
      expect(JustificacionPrecio.normalizar(null), isNull);
      expect(JustificacionPrecio.normalizar('   \n  '), isNull);
    });

    test('quita saltos de línea y espacios repetidos', () {
      expect(
        JustificacionPrecio.normalizar(
          '  Incluye\ntraslado   y\r\ndos pasadas ',
        ),
        'Incluye traslado y dos pasadas',
      );
    });

    test('recorta a 500 caracteres', () {
      final largo = 'a' * 700;
      expect(JustificacionPrecio.normalizar(largo)!.length, 500);
    });
  });

  test('el total estimado es decimal exacto, sin redondeo binario', () {
    expect(
      totalEstimado(Decimal.parse('80.1'), Decimal.parse('118.3')),
      Decimal.parse('9475.83'),
    );
    expect(totalEstimado(null, Decimal.one), isNull);
  });

  testWidgets('el campo no admite saltos de línea y cuenta los caracteres', (
    tester,
  ) async {
    final c = TextEditingController();
    await tester.pumpWidget(_app(CampoJustificacionPrecio(controller: c)));
    await tester.enterText(
      find.byKey(const ValueKey('campo-justificacion-precio')),
      'Dos\npasadas',
    );
    await tester.pump();
    expect(c.text, 'Dospasadas');
    expect(find.text('10 de 500'), findsOneWidget);
  });

  testWidgets('el campo se detiene en 500 caracteres', (tester) async {
    final c = TextEditingController();
    await tester.pumpWidget(_app(CampoJustificacionPrecio(controller: c)));
    await tester.enterText(
      find.byKey(const ValueKey('campo-justificacion-precio')),
      'x' * 600,
    );
    await tester.pump();
    expect(c.text.length, 500);
    expect(find.text('500 de 500'), findsOneWidget);
  });

  group('la etiqueta se lee completa en 360 dp', () {
    const etiqueta = 'Justificación del precio (opcional)';

    setUpAll(() async {
      final fuente = FontLoader('Manrope')
        ..addFont(rootBundle.load('assets/fonts/Manrope.ttf'));
      await fuente.load();
    });

    Future<void> montar(
      WidgetTester tester,
      Flavor flavor,
      double escala,
      TextEditingController controlador,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          debugShowCheckedModeBanner: false,
          theme: AgrocomThemeCampo.construir(
            modo: ModoVisualCampo.claro,
            flavor: flavor,
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(escala)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: CampoJustificacionPrecio(controller: controlador),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Ancho natural en una línea contra el que recibió: si es mayor y no
    /// pasó a otra línea, el texto está cortado.
    void sinRecorte(WidgetTester tester) {
      final parrafo = tester.renderObject<RenderParagraph>(find.text(etiqueta));
      expect(parrafo.didExceedMaxLines, isFalse, reason: 'cortada con «…»');
      final completo = TextPainter(
        text: parrafo.text,
        textDirection: TextDirection.ltr,
        textScaler: parrafo.textScaler,
      )..layout(maxWidth: parrafo.constraints.maxWidth);
      expect(parrafo.size.height, greaterThanOrEqualTo(completo.height));
      completo.dispose();
    }

    for (final flavor in Flavor.values) {
      for (final valor in ['', 'Lote parejo y con buen acceso']) {
        testWidgets('${flavor.name} al 200 %, con «$valor»', (tester) async {
          final semantica = tester.ensureSemantics();
          final c = TextEditingController(text: valor);
          addTearDown(c.dispose);
          await montar(tester, flavor, 2, c);
          expect(tester.takeException(), isNull);
          sinRecorte(tester);
          final caja = tester.getRect(find.text(etiqueta));
          final linea = tester.getRect(find.byType(EditableText));
          expect(caja.bottom, lessThanOrEqualTo(linea.top));
          expect(caja.left, linea.left);
          expect(caja.right, lessThanOrEqualTo(360 - 16));
          // El lector la anuncia una sola vez, en el propio campo.
          final nodo = find.bySemanticsLabel(RegExp(RegExp.escape(etiqueta)));
          expect(nodo, findsOneWidget);
          expect(
            tester
                .getSemantics(find.byType(EditableText))
                .getSemanticsData()
                .label,
            contains(etiqueta),
          );
          semantica.dispose();
        });
      }

      testWidgets('${flavor.name} al 100 % sigue dentro del campo', (
        tester,
      ) async {
        final c = TextEditingController();
        addTearDown(c.dispose);
        await montar(tester, flavor, 1, c);
        sinRecorte(tester);
        expect(
          tester
              .widget<TextField>(find.byType(TextField))
              .decoration!
              .labelText,
          etiqueta,
        );
      });
    }

    testWidgets('al cambiar el tamaño de letra conserva el foco', (
      tester,
    ) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await montar(tester, Flavor.cliente, 1, c);
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      final antes = tester.state(find.byType(EditableText));
      await montar(tester, Flavor.cliente, 2, c);
      final despues = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      expect(despues, same(antes));
      expect(despues.widget.focusNode.hasFocus, isTrue);
    });
  });

  testWidgets('el total de solo lectura muestra hectáreas por precio', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        TotalSoloLectura(
          hectareas: Decimal.parse('80'),
          precioHa: Decimal.parse('118'),
        ),
      ),
    );
    expect(find.text('Total estimado'), findsOneWidget);
    expect(find.textContaining('9.440'), findsWidgets);
    // No hay ningún campo editable en el total.
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('sin precio el total pide escribirlo', (tester) async {
    await tester.pumpWidget(
      _app(TotalSoloLectura(hectareas: Decimal.parse('80'), precioHa: null)),
    );
    expect(find.text('Escribe el precio'), findsOneWidget);
  });
}
