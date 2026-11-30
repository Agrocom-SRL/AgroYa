import 'package:agrocom_field/nucleo/ui/componentes/hoja_inferior_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'un contenido más alto que la pantalla se desplaza en vez de desbordar',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => mostrarHojaInferiorCampo<void>(
                  context: context,
                  builder: (_) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [for (var i = 0; i < 40; i++) Text('Línea $i')],
                  ),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('no pasa de la fracción pedida y, sin desplazar, deja fijo lo '
      'que el contenido no pone en su scroll', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => mostrarHojaInferiorCampo<void>(
                context: context,
                fraccionAltoMaximo: 0.5,
                desplazable: false,
                builder: (_) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Título fijo'),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            for (var i = 0; i < 40; i++) Text('Línea $i'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(HojaInferiorCampo)).height,
      lessThanOrEqualTo(400),
    );
    final titulo = tester.getTopLeft(find.text('Título fijo'));
    await tester.drag(find.text('Línea 3'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Título fijo')), titulo);
  });
}
