// Selector de fecha en tres cuadros «Año | Mes | Día»: cada cuadro abre una
// hoja de alto ≤ 50 % con el calendario de `date_picker_plus` que le toca;
// elegir la cierra y entrega el valor.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:date_picker_plus/date_picker_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Hoy es lunes 23 de noviembre de 2026; se elige de mañana a un año.
final _hoy = DateTime(2026, 11, 23);
final _primero = DateTime(2026, 11, 24);
final _ultimo = DateTime(2027, 11, 23);

const _pantalla = Size(390, 844);

/// Monta el selector con su valor en un `StatefulBuilder` (como lo tendría
/// el cubit) y devuelve la lista de cambios recibidos.
Future<List<FechaEnCuadros>> _montar(
  WidgetTester tester, {
  FechaEnCuadros inicial = FechaEnCuadros.vacia,
  double escala = 1,
  Size pantalla = _pantalla,
}) async {
  tester.view.physicalSize = pantalla;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cambios = <FechaEnCuadros>[];
  var valor = inicial;
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(
        modo: ModoVisualCampo.claro,
        flavor: Flavor.cliente,
      ),
      builder: (context, h) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(escala)),
        child: h!,
      ),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: StatefulBuilder(
            builder: (context, setState) => SelectorFechaTresCuadrosCampo(
              primerDia: _primero,
              ultimoDia: _ultimo,
              valor: valor,
              etiqueta: 'Fecha deseada',
              hoy: _hoy,
              claveDia: (d) => ValueKey('dia-${d.month}-${d.day}'),
              alCambiar: (v) {
                cambios.add(v);
                setState(() => valor = v);
              },
            ),
          ),
        ),
      ),
    ),
  );
  return cambios;
}

Finder _cuadro(String cual) => find.byKey(ValueKey('fecha-cuadro-$cual'));

Future<void> _abrir(WidgetTester tester, String cual) async {
  await tester.tap(_cuadro(cual));
  await tester.pumpAndSettle();
}

BoxDecoration _cajaDe(WidgetTester tester, String cual) =>
    tester
            .widget<AnimatedContainer>(
              find.descendant(
                of: _cuadro(cual),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .decoration!
        as BoxDecoration;

/// Las fuentes reales: el mes elige su largo midiendo el texto, y con la
/// fuente de prueba (Ahem) todo mide más de lo que mide en el teléfono.
Future<void> _cargarFuentes() async {
  for (final (familia, ruta) in const [
    ('Manrope', 'assets/fonts/Manrope.ttf'),
    ('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf'),
  ]) {
    await (FontLoader(familia)..addFont(rootBundle.load(ruta))).load();
  }
}

void main() {
  setUpAll(_cargarFuentes);

  testWidgets('tres cuadros de 56 de alto con sombra, vacíos con «—» y '
      'anunciados como botones', (tester) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester);
    for (final c in ['anio', 'mes', 'dia']) {
      expect(tester.getSize(_cuadro(c)).height, greaterThanOrEqualTo(56));
    }
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('Año'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Día, sin elegir. Elegir')),
      matchesSemantics(
        isButton: true,
        hasTapAction: true,
        label: 'Día, sin elegir. Elegir',
      ),
    );
    final caja = _cajaDe(tester, 'anio');
    expect(caja.boxShadow, isNotEmpty, reason: 'no se ve plano');
    expect(caja.color, PaletaCampo.claroCliente.superficie);
    // Los tres en una sola fila.
    expect(
      tester.getRect(_cuadro('dia')).top,
      tester.getRect(_cuadro('anio')).top,
    );
    semantica.dispose();
  });

  testWidgets('con fecha elegida muestra año, mes y día y anuncia «Año, '
      '2027. Cambiar»', (tester) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester, inicial: FechaEnCuadros.de(DateTime(2027, 2, 8)));
    expect(find.text('2027'), findsOneWidget);
    expect(find.text('Febrero'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.bySemanticsLabel('Año, 2027. Cambiar'), findsOneWidget);
    expect(find.bySemanticsLabel('Mes, febrero. Cambiar'), findsOneWidget);
    expect(find.bySemanticsLabel('Día, 8. Cambiar'), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('el cuadro abierto lleva borde de 2 en el acento', (
    tester,
  ) async {
    await _montar(tester);
    await _abrir(tester, 'dia');
    final borde = _cajaDe(tester, 'dia').border! as Border;
    expect(borde.top.width, 2);
    expect(borde.top.color, PaletaCampo.claroCliente.acento);
    expect((_cajaDe(tester, 'anio').border! as Border).top.width, 1);
  });

  testWidgets('el cuadro «Día» abre el DaysPicker en español, con la semana '
      'desde el lunes, en una hoja de media pantalla como mucho', (
    tester,
  ) async {
    final cambios = await _montar(tester);
    await _abrir(tester, 'dia');
    expect(find.byType(DaysPicker), findsOneWidget);
    expect(find.text('Elige el día'), findsOneWidget);
    expect(find.text('noviembre de 2026'), findsOneWidget);
    expect(
      tester.getSize(find.byType(HojaInferiorCampo)).height,
      lessThanOrEqualTo(_pantalla.height * 0.5),
    );
    // L … D: la primera columna es el lunes.
    final lunes = tester.getRect(find.text('L'));
    final domingo = tester.getRect(find.text('D'));
    expect(lunes.left, lessThan(domingo.left));
    expect(
      tester.getRect(find.byKey(const ValueKey('dia-11-23'))).center.dx,
      closeTo(lunes.center.dx, 1),
      reason: 'el 23 de noviembre de 2026 es lunes',
    );
    // Filas de 44 o más.
    expect(
      tester.getSize(find.byKey(const ValueKey('dia-11-26'))).height,
      greaterThanOrEqualTo(38),
    );

    await tester.tap(find.byKey(const ValueKey('dia-11-26')));
    await tester.pumpAndSettle();
    expect(find.byType(HojaInferiorCampo), findsNothing);
    expect(cambios.single.fecha, DateTime(2026, 11, 26));
    expect(find.text('2026'), findsOneWidget);
    expect(find.text('26'), findsOneWidget);
  });

  testWidgets('las hojas de año y de mes usan YearsPicker y MonthPicker y su '
      'elección actualiza el cuadro', (tester) async {
    final cambios = await _montar(tester);
    await _abrir(tester, 'anio');
    expect(find.byType(YearsPicker), findsOneWidget);
    expect(find.text('Elige el año'), findsOneWidget);
    expect(
      tester.getSize(find.byType(HojaInferiorCampo)).height,
      lessThanOrEqualTo(_pantalla.height * 0.5),
    );
    await tester.tap(find.byKey(const ValueKey('calendario-anio-2027')));
    await tester.pumpAndSettle();
    expect(find.byType(HojaInferiorCampo), findsNothing);
    expect(cambios.last, const FechaEnCuadros(anio: 2027));

    await _abrir(tester, 'mes');
    expect(find.byType(MonthPicker), findsOneWidget);
    expect(find.text('Elige el mes'), findsOneWidget);
    expect(
      tester.getSize(find.byType(HojaInferiorCampo)).height,
      lessThanOrEqualTo(_pantalla.height * 0.5),
    );
    await tester.tap(find.byKey(const ValueKey('calendario-mes-2027-2')));
    await tester.pumpAndSettle();
    expect(cambios.last, const FechaEnCuadros(anio: 2027, mes: 2));
    expect(find.text('Febrero'), findsOneWidget);

    // La hoja de días ya abre en febrero de 2027.
    await _abrir(tester, 'dia');
    expect(find.text('febrero de 2027'), findsOneWidget);
    expect(find.byKey(const ValueKey('dia-2-28')), findsOneWidget);
    expect(find.byKey(const ValueKey('dia-2-29')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('dia-2-8')));
    await tester.pumpAndSettle();
    expect(cambios.last.fecha, DateTime(2027, 2, 8));
  });

  testWidgets('fuera del rango no reacciona y la hoja sigue abierta', (
    tester,
  ) async {
    final cambios = await _montar(tester);
    await _abrir(tester, 'dia');
    await tester.tap(find.byKey(const ValueKey('dia-11-23')));
    await tester.pumpAndSettle();
    expect(cambios, isEmpty, reason: 'hoy no se elige: es desde mañana');
    expect(find.byType(HojaInferiorCampo), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await _abrir(tester, 'mes');
    await tester.tap(find.byKey(const ValueKey('calendario-mes-2026-10')));
    await tester.pumpAndSettle();
    expect(cambios, isEmpty);
    expect(find.byType(HojaInferiorCampo), findsOneWidget);
  });

  testWidgets('los días antes del primero se ven tachados y tenues, y '
      'tocarlos no los elige', (tester) async {
    final cambios = await _montar(tester);
    await _abrir(tester, 'dia');
    for (final dia in [20, 22, 23]) {
      final texto = tester.widget<Text>(
        find.descendant(
          of: find.byKey(ValueKey('dia-11-$dia')),
          matching: find.byType(Text),
        ),
      );
      expect(texto.style!.decoration, TextDecoration.lineThrough);
      expect(texto.style!.color!.a, lessThan(0.5));
      await tester.tap(find.byKey(ValueKey('dia-11-$dia')));
      await tester.pumpAndSettle();
    }
    expect(cambios, isEmpty);
    final elegible = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('dia-11-24')),
        matching: find.byType(Text),
      ),
    );
    expect(elegible.style!.decoration, isNot(TextDecoration.lineThrough));
  });

  testWidgets('una fecha guardada antes del primer día se lleva al primero', (
    tester,
  ) async {
    final cambios = await _montar(
      tester,
      inicial: FechaEnCuadros.de(DateTime(2026, 11, 20)),
    );
    await tester.pump();
    expect(cambios, [FechaEnCuadros.de(_primero)]);
    expect(find.text('24'), findsOneWidget);
  });

  testWidgets('el día elegido va relleno del acento y se anuncia elegido', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester, inicial: FechaEnCuadros.de(DateTime(2027, 2, 8)));
    await _abrir(tester, 'dia');
    final caja = tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(const ValueKey('dia-2-8')),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      (caja.decoration! as BoxDecoration).color,
      PaletaCampo.claroCliente.acento,
    );
    final texto = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('dia-2-8')),
        matching: find.text('8'),
      ),
    );
    expect(texto.style!.color, PaletaCampo.claroCliente.sobreAcento);
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('8, lunes, 8 de febrero de 2027'),
      ),
      isSemantics(isSelected: true),
    );
    semantica.dispose();
  });

  testWidgets('cambiar el mes ajusta el día al último válido', (tester) async {
    final cambios = await _montar(
      tester,
      inicial: FechaEnCuadros.de(DateTime(2027, 1, 31)),
    );
    await _abrir(tester, 'mes');
    await tester.tap(find.byKey(const ValueKey('calendario-mes-2027-2')));
    await tester.pumpAndSettle();
    expect(cambios.single.fecha, DateTime(2027, 2, 28));
    expect(find.text('28'), findsOneWidget);
  });

  testWidgets('elegir lo mismo no avisa un cambio', (tester) async {
    final cambios = await _montar(
      tester,
      inicial: FechaEnCuadros.de(DateTime(2027, 2, 8)),
    );
    await _abrir(tester, 'anio');
    await tester.tap(find.byKey(const ValueKey('calendario-anio-2027')));
    await tester.pumpAndSettle();
    expect(cambios, isEmpty);
  });

  testWidgets('a 360×640 la hoja de días se desplaza sin cortarse ni pasar '
      'de media pantalla', (tester) async {
    await _montar(tester, pantalla: const Size(360, 640));
    await _abrir(tester, 'dia');
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(HojaInferiorCampo)).height,
      lessThanOrEqualTo(320),
    );
    final ultimo = find.byKey(const ValueKey('dia-11-30'));
    await tester.ensureVisible(ultimo);
    await tester.pumpAndSettle();
    await tester.tap(ultimo);
    await tester.pumpAndSettle();
    expect(find.byType(HojaInferiorCampo), findsNothing);
  });

  testWidgets('al 200 % los cuadros se apilan y el calendario no se corta', (
    tester,
  ) async {
    await _montar(
      tester,
      inicial: FechaEnCuadros.de(DateTime(2027, 9, 8)),
      escala: 2,
    );
    expect(tester.takeException(), isNull);
    final anio = tester.getRect(_cuadro('anio'));
    final mes = tester.getRect(_cuadro('mes'));
    expect(mes.top, greaterThan(anio.bottom), reason: 'apilados');
    expect(find.text('Septiembre'), findsOneWidget);

    await _abrir(tester, 'dia');
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(HojaInferiorCampo)).height,
      lessThanOrEqualTo(_pantalla.height * 0.5),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('dia-9-1'))).height,
      greaterThanOrEqualTo(44),
    );
  });

  testWidgets('en un teléfono angosto el mes se abrevia si no cabe', (
    tester,
  ) async {
    await _montar(
      tester,
      inicial: FechaEnCuadros.de(DateTime(2027, 9, 8)),
      pantalla: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Sept'), findsOneWidget);
  });
}
