// Reglas de importación de la arquitectura (ADR 0009 de este repo, reglas 2
// y 5). Es parte del humo mínimo del CI: corre en todo PR.
//
// - `cliente/` y `operador/` no se importan entre sí.
// - `nucleo/` no importa de ningún flavor.
// - `main_cliente.dart` no importa del operador ni `main_operador.dart` del
//   cliente.

import 'package:flutter_test/flutter_test.dart';

import 'grafo_importaciones.dart';

void main() {
  final grafo = cargarGrafo();

  /// Pares `origen -> destino` donde el origen cumple [desde] y el destino
  /// cumple [hacia].
  List<String> cruces(
    bool Function(String) desde,
    bool Function(String) hacia,
  ) => [
    for (final e in grafo.entries)
      if (desde(e.key))
        for (final d in e.value)
          if (hacia(d)) '${e.key} -> $d',
  ]..sort();

  bool enCliente(String r) => r.startsWith('cliente/');
  bool enOperador(String r) => r.startsWith('operador/');
  bool enNucleo(String r) => r.startsWith('nucleo/');
  bool enFlavor(String r) => enCliente(r) || enOperador(r);

  test('lib/cliente no importa de lib/operador', () {
    expect(cruces(enCliente, enOperador), isEmpty);
  });

  test('lib/operador no importa de lib/cliente', () {
    expect(cruces(enOperador, enCliente), isEmpty);
  });

  test('lib/nucleo no importa de ningún flavor', () {
    expect(cruces(enNucleo, enFlavor), isEmpty);
  });

  test('main_cliente.dart no importa del operador', () {
    expect(cruces((r) => r == 'main_cliente.dart', enOperador), isEmpty);
  });

  test('main_operador.dart no importa del cliente', () {
    expect(cruces((r) => r == 'main_operador.dart', enCliente), isEmpty);
  });
}
