// Las filas de datos de una solicitud son simétricas y el campo de la
// justificación lleva su ícono a la altura de la primera línea.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/precio/presentation/campo_justificacion_precio.dart';
import 'package:agroya/nucleo/marketplace/solicitudes/presentation/fila_dato_solicitud.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> montar(WidgetTester tester, Widget hijo, [double escala = 1]) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(escala)),
          child: Scaffold(body: SingleChildScrollView(child: hijo)),
        ),
      ),
    );
  }

  const valores = [
    '180 ha',
    'Sorgo',
    'Muchos',
    'Glifosato 480 SL, 2 L por hectárea con adherente',
  ];
  const etiquetas = ['Superficie', 'Cultivo', 'Obstáculos', 'Producto'];

  final filas = ListaDatosSolicitud(
    filas: [
      for (var i = 0; i < valores.length; i++)
        FilaDatoSolicitud(
          icono: Icons.grass_rounded,
          etiqueta: etiquetas[i],
          valor: valores[i],
        ),
    ],
  );

  testWidgets('valores al mismo borde y centrados con su etiqueta', (
    tester,
  ) async {
    await montar(tester, filas);
    final bordes = {
      for (final v in valores) tester.getRect(find.text(v)).right,
    };
    expect(bordes, {360.0});
    for (var i = 0; i < valores.length; i++) {
      final centro = tester.getCenter(find.text(valores[i])).dy;
      expect(
        tester.getCenter(find.text(etiquetas[i])).dy,
        moreOrLessEquals(centro, epsilon: 0.5),
      );
      expect(
        tester.getCenter(find.byIcon(Icons.grass_rounded).at(i)).dy,
        moreOrLessEquals(centro, epsilon: 0.5),
      );
    }
  });

  testWidgets('al 200 % el valor baja bajo la etiqueta', (tester) async {
    await montar(tester, filas, 2);
    expect(tester.takeException(), isNull);
    for (var i = 0; i < valores.length; i++) {
      expect(
        tester.getTopLeft(find.text(valores[i])).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text(etiquetas[i])).dy),
      );
    }
  });

  testWidgets('el ícono de la justificación va con la primera línea', (
    tester,
  ) async {
    final controlador = TextEditingController(text: 'Lote parejo');
    addTearDown(controlador.dispose);
    await montar(tester, CampoJustificacionPrecio(controller: controlador));
    await tester.pumpAndSettle();
    final icono = tester.getRect(find.byIcon(Icons.sticky_note_2_outlined));
    final linea = tester.getRect(find.byType(EditableText));
    final etiqueta = tester.getRect(
      find.text('Justificación del precio (opcional)'),
    );
    debugPrint('icono=$icono linea=$linea etiqueta=$etiqueta');
    expect(icono.right, lessThanOrEqualTo(etiqueta.left));
    expect(icono.center.dy, lessThan(linea.center.dy + 1));
    expect(icono.bottom, greaterThan(linea.top));
  });
}
