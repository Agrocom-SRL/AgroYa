// Ayuda de pruebas: pasa el primer paso del registro (ADR 0071, «Verifica tu
// número») con el repositorio demo, que da el celular por verificado tras dos
// consultas, sin WhatsApp real.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Escribe [celular], continúa y deja correr el sondeo demo hasta que la
/// pantalla de verificación entrega el token y el registro sigue en su
/// paso 1 de datos.
Future<void> verificarCelularEnRegistro(
  WidgetTester tester, {
  String celular = '77123456',
}) async {
  await tester.pump();
  // Si el registro ya pasó por la verificación (se remontó con otra escala),
  // no hay nada que hacer.
  if (find.byKey(const Key('verificacion-celular')).evaluate().isEmpty) return;
  final campo = find.descendant(
    of: find.byKey(const Key('verificacion-celular')),
    matching: find.byType(TextFormField),
  );
  await tester.enterText(campo, celular);
  final continuar = find.byKey(const Key('verificacion-continuar'));
  await tester.ensureVisible(continuar);
  await tester.pump();
  await tester.tap(continuar);
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 500));
    if (find.byKey(const Key('verificacion-codigo')).evaluate().isEmpty &&
        find.byKey(const Key('verificacion-celular')).evaluate().isEmpty) {
      break;
    }
  }
  await tester.pumpAndSettle();
}
