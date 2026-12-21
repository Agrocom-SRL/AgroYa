import 'package:agroya/nucleo/ui/organismos/ruta_alarma_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

enum _Respuesta { ahoraNo }

void main() {
  Future<_Respuesta?> abrir(WidgetTester tester, {Widget? contenido}) async {
    _Respuesta? respuesta;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              respuesta = await Navigator.of(context).push<_Respuesta>(
                MaterialPageRoute(
                  builder: (_) => RutaAlarmaCampo<_Respuesta>(
                    respuestaAlVolver: _Respuesta.ahoraNo,
                    contenido: contenido,
                  ),
                ),
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    // Los pulsos de vibración siguen 6 × 1,5 s; se dejan correr.
    await tester.pumpAndSettle(const Duration(seconds: 10));
    return respuesta;
  }

  testWidgets('volver responde «Ahora no» en lugar de cerrar sin respuesta', (
    tester,
  ) async {
    final respuesta = await abrir(tester, contenido: const Text('alarma'));
    expect(respuesta, _Respuesta.ahoraNo);
    expect(find.text('alarma'), findsNothing);
  });

  testWidgets('sin contenido no muestra nada', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RutaAlarmaCampo<_Respuesta>(
          respuestaAlVolver: _Respuesta.ahoraNo,
          contenido: null,
        ),
      ),
    );
    expect(find.byType(PopScope), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });
}
