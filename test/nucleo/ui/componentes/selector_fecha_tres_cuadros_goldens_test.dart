// Golden tests de `SelectorFechaTresCuadrosCampo` en el claro del cliente a
// 360×640: la fila vacía y con fecha, y cada hoja abierta (año, mes y día,
// también con el texto al 200 %).
//
// Se regeneran con
//   flutter test --update-goldens test/nucleo/ui/componentes/selector_fecha_tres_cuadros_goldens_test.dart
// y se revisan a ojo antes de commitear.

import 'dart:io' show Platform;

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// El render de texto difiere entre macOS y Linux: los golden de referencia
/// se generan en macOS y en CI (Linux) se omiten.
final bool _saltar = !Platform.isMacOS;

final _hoy = DateTime(2026, 11, 23);

Future<void> _cargarFuentes() async {
  for (final (familia, ruta) in const [
    ('Manrope', 'assets/fonts/Manrope.ttf'),
    ('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(familia)..addFont(rootBundle.load(ruta))).load();
  }
}

Future<void> _montar(
  WidgetTester tester, {
  required FechaEnCuadros valor,
  double escala = 1,
}) async {
  tester.view.physicalSize = const Size(360, 640) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(
        modo: ModoVisualCampo.claro,
        flavor: Flavor.cliente,
      ),
      builder: (context, h) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(escala),
          disableAnimations: true,
        ),
        child: h!,
      ),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
          child: Align(
            alignment: Alignment.topCenter,
            child: SelectorFechaTresCuadrosCampo(
              primerDia: DateTime(2026, 11, 24),
              ultimoDia: DateTime(2027, 11, 23),
              valor: valor,
              etiqueta: 'Fecha deseada',
              hoy: _hoy,
              alCambiar: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_cargarFuentes);

  final elegida = FechaEnCuadros.de(DateTime(2026, 12, 15));

  final escenas = <String, (FechaEnCuadros, String?, double)>{
    'fila_vacia': (FechaEnCuadros.vacia, null, 1),
    'fila_elegida': (elegida, null, 1),
    'hoja_anio': (elegida, 'anio', 1),
    'hoja_mes': (elegida, 'mes', 1),
    'hoja_dia': (elegida, 'dia', 1),
    'hoja_dia_vacia': (FechaEnCuadros.vacia, 'dia', 1),
    'hoja_dia_texto200': (elegida, 'dia', 2),
  };

  for (final MapEntry(key: nombre, value: (valor, abrir, escala))
      in escenas.entries) {
    testWidgets('selector de fecha · $nombre', (tester) async {
      await _montar(tester, valor: valor, escala: escala);
      if (abrir != null) {
        await tester.tap(find.byKey(ValueKey('fecha-cuadro-$abrir')));
        await tester.pumpAndSettle();
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/selector_fecha_$nombre.png'),
      );
    }, skip: _saltar);
  }
}
