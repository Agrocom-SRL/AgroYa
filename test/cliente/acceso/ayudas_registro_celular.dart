// Ayudas para recorrer el registro del cliente por celular (ADR 0045) con la
// app real y los repositorios demo. Sin `pumpAndSettle`: la cuenta regresiva
// del código mantiene temporizadores vivos.

import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> asentarRegistro(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _tocar(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await asentarRegistro(tester);
}

/// Nombre y apellido, las casillas legales (van en el primer paso, ADR 0060)
/// y «Continuar».
Future<void> escribirNombreRegistro(
  WidgetTester tester, {
  String nombre = 'Ana',
  String apellido = 'Roca',
}) async {
  await tester.enterText(find.byKey(const Key('paso-nombre-nombre')), nombre);
  await tester.enterText(
    find.byKey(const Key('paso-nombre-apellido')),
    apellido,
  );
  await tester.pump();
  await _tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
  await _tocar(
    tester,
    find.descendant(
      of: find.byKey(const Key('registro-acepta-legal')),
      matching: find.byType(Checkbox),
    ),
  );
  await _tocar(tester, find.byKey(const Key('paso-nombre-continuar')));
}

/// Correo, celular de contacto y cédula; deja la pantalla en «Escribe el
/// código».
Future<void> enviarCodigoRegistro(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('paso-celular-correo')),
    'ana@example.com',
  );
  await tester.enterText(
    find.byKey(const Key('registro-otro-celular')),
    '70000000',
  );
  await tester.enterText(
    find.byKey(const Key('registro-cedula')),
    '1234567 LP',
  );
  await tester.pump();
  await _tocar(tester, find.byKey(const Key('paso-celular-enviar')));
}

/// Escribe el código válido de la demo.
Future<void> escribirCodigoRegistro(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('campo-codigo-celular')),
    VerificacionCodigoDemo.codigoValido,
  );
  await asentarRegistro(tester);
}
