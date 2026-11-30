// Selector de fecha en tres cuadros «Año | Mes | Día»: cada cuadro abre una
// hoja de alto ≤ 50 % con sus opciones; elegir la cierra y entrega el valor.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// De mañana (martes 24 de noviembre de 2026) a un año.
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

  testWidgets('tres cuadros de 56 de alto, vacíos con «—» y anunciados '
      'como botones', (tester) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester);
    for (final c in ['anio', 'mes', 'dia']) {
      expect(tester.getSize(_cuadro(c)).height, greaterThanOrEqualTo(56));
    }
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('Año'), findsOneWidget);
    expect(find.text('Mes'), findsOneWidget);
    expect(find.text('Día'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Día, sin elegir. Elegir')),
      matchesSemantics(
        isButton: true,
        hasTapAction: true,
        label: 'Día, sin elegir. Elegir',
      ),
    );
    // Los tres en una sola fila.
    final anio = tester.getRect(_cuadro('anio'));
    final dia = tester.getRect(_cuadro('dia'));
    expect(dia.top, anio.top);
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

  testWidgets('la hoja de días no pasa del 50 % de la pantalla; elegir la '
      'cierra y completa la fecha', (tester) async {
    final cambios = await _montar(tester);
    await _abrir(tester, 'dia');
    expect(find.byType(HojaInferiorCampo), findsOneWidget);
    expect(find.text('Elige el día de noviembre de 2026'), findsOneWidget);
    expect(find.text('Fecha deseada'), findsOneWidget);
    final alto = tester.getSize(find.byType(HojaInferiorCampo)).height;
    expect(alto, lessThanOrEqualTo(_pantalla.height * 0.5));
    // Las casillas miden 48 o más.
    expect(
      tester.getSize(find.byKey(const ValueKey('dia-11-26'))).height,
      greaterThanOrEqualTo(48),
    );

    await tester.tap(find.byKey(const ValueKey('dia-11-26')));
    await tester.pumpAndSettle();
    expect(find.byType(HojaInferiorCampo), findsNothing);
    expect(cambios.single.fecha, DateTime(2026, 11, 26));
    expect(find.text('2026'), findsOneWidget);
    expect(find.text('26'), findsOneWidget);
  });

  testWidgets('las hojas de año y de mes caben en el 50 % y su elección '
      'actualiza el cuadro', (tester) async {
    final cambios = await _montar(tester);
    await _abrir(tester, 'anio');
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
    expect(find.text('Elige el mes de 2027'), findsOneWidget);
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
    expect(find.text('Elige el día de febrero de 2027'), findsOneWidget);
    expect(find.byKey(const ValueKey('dia-2-28')), findsOneWidget);
    expect(find.byKey(const ValueKey('dia-2-29')), findsNothing);
    await tester.tap(find.bySemanticsLabel('lunes 8 de febrero de 2027'));
    await tester.pumpAndSettle();
    expect(cambios.last.fecha, DateTime(2027, 2, 8));
  });

  testWidgets('fuera del rango las casillas no reaccionan y siguen la hoja '
      'abierta', (tester) async {
    final cambios = await _montar(tester);
    await _abrir(tester, 'dia');
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('lunes 23 de noviembre de 2026'),
      ),
      isSemantics(isEnabled: false, hasEnabledState: true),
    );
    await tester.tap(find.byKey(const ValueKey('dia-11-23')));
    await tester.pumpAndSettle();
    expect(cambios, isEmpty, reason: 'un día pasado no se elige');
    expect(find.byType(HojaInferiorCampo), findsOneWidget);

    // Cierra arrastrando y prueba los meses fuera del rango.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await _abrir(tester, 'mes');
    expect(
      tester.getSemantics(find.bySemanticsLabel('octubre de 2026')),
      isSemantics(isEnabled: false, hasEnabledState: true),
    );
    await tester.tap(find.byKey(const ValueKey('calendario-mes-2026-10')));
    await tester.pumpAndSettle();
    expect(cambios, isEmpty);
  });

  testWidgets('el día elegido se marca con borde de 2 en el acento, no solo '
      'color', (tester) async {
    await _montar(tester, inicial: FechaEnCuadros.de(DateTime(2027, 2, 8)));
    await _abrir(tester, 'dia');
    expect(
      tester.getSemantics(find.bySemanticsLabel('lunes 8 de febrero de 2027')),
      isSemantics(isSelected: true),
    );
    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byKey(const ValueKey('dia-2-8')),
            matching: find.byType(Material),
          )
          .first,
    );
    final forma = material.shape! as RoundedRectangleBorder;
    expect(forma.side.width, 2);
    expect(forma.side.color, PaletaCampo.claroCliente.acento);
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

  testWidgets('al 200 % los cuadros se apilan y la hoja de días va de a 4 '
      'sin cortarse', (tester) async {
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
    final d1 = tester.getRect(find.byKey(const ValueKey('dia-9-1')));
    final d5 = tester.getRect(find.byKey(const ValueKey('dia-9-5')));
    expect(d5.top, greaterThan(d1.bottom), reason: 'cuatro por fila');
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
