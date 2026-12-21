// Ayuda de pruebas: pasa el paso «correo → código» del acceso y el registro
// (ADR 0053) con la verificación demo, cuyo código válido es `000000`.

import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Escribe el correo [celular] (ADR 0053) y, en el registro, el celular de
/// contacto obligatorio; pide el código, escribe el código demo y deja correr la
/// confirmación hasta que la pantalla entrega el token.
Future<void> verificarCelularEnRegistro(
  WidgetTester tester, {
  String celular = 'operador@example.com',
}) async {
  await tester.pump();
  // Si el registro ya pasó por la verificación (se remontó con otra escala),
  // no hay nada que hacer.
  if (find.byKey(const Key('paso-celular-enviar')).evaluate().isEmpty) return;
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('paso-celular-correo')),
      matching: find.byType(EditableText),
    ),
    celular,
  );
  // En el registro el celular de contacto es obligatorio (sin verificar).
  final otroCelular = find.descendant(
    of: find.byKey(const Key('registro-otro-celular')),
    matching: find.byType(EditableText),
  );
  if (otroCelular.evaluate().isNotEmpty) {
    await tester.enterText(otroCelular, '70000000');
  }
  // Y la cédula de identidad (ADR 0056).
  final cedula = find.descendant(
    of: find.byKey(const Key('registro-cedula')),
    matching: find.byType(EditableText),
  );
  if (cedula.evaluate().isNotEmpty) {
    await tester.enterText(cedula, '1234567 LP');
  }
  final enviar = find.byKey(const Key('paso-celular-enviar'));
  await tester.ensureVisible(enviar);
  await tester.pump();
  await tester.tap(enviar);
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byKey(const Key('campo-codigo-celular')).evaluate().isNotEmpty) {
      break;
    }
  }
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('campo-codigo-celular')),
      matching: find.byType(EditableText),
    ),
    VerificacionCodigoDemo.codigoValido,
  );
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 200));
    if (find.byKey(const Key('campo-codigo-celular')).evaluate().isEmpty) {
      break;
    }
  }
  // Sin `pumpAndSettle`: ante una falla la vista del código sigue montada
  // (oculta) con su cuenta regresiva.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}
