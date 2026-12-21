// Las pantallas no declaran colores ni radios propios: usan los tokens de
// `lib/nucleo/ui` (DESIGN.md). Este test recorre `lib/` fuera de
// `nucleo/ui` y falla ante un color o radio literal, y ante un color crudo
// de `ColoresCampo` o de `Colors` (salvo `Colors.transparent`): una pantalla
// solo lee roles de `context.paleta` (ADR 0060, punto 3).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Usos de `ColoresCampo.*` fuera de `nucleo/ui` al aceptar el ADR 0060
/// (ruta → cantidad). La lista solo puede achicarse: la prueba falla si
/// aparece un uso nuevo y también si un archivo de la lista baja su cuenta
/// (o deja de existir), para que se actualice en el mismo PR. Los paga la
/// fase de paleta (ADR 0060 §4, fase 6).
const _deudaColoresCampo = <String, int>{
  'lib/cliente/acceso/presentation/onboarding_pantalla.dart': 1,
  'lib/cliente/propiedades/presentation/mapa_punto_central_campo.dart': 1,
  'lib/nucleo/auth/presentation/portada_acceso_pantalla.dart': 1,
  'lib/nucleo/marketplace/ui/configuracion_mapa.dart': 2,
  'lib/operador/negociacion/presentation/mapa_solicitudes_google.dart': 1,
};

void main() {
  final archivos = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.contains('lib/nucleo/ui/'))
      .where((f) => !f.path.endsWith('.g.dart'))
      .toList();

  void sinCoincidencias(RegExp patron, String que) {
    final malos = <String>[];
    for (final f in archivos) {
      final lineas = f.readAsLinesSync();
      for (var i = 0; i < lineas.length; i++) {
        if (patron.hasMatch(lineas[i])) malos.add('${f.path}:${i + 1}');
      }
    }
    expect(malos, isEmpty, reason: '$que fuera de nucleo/ui: $malos');
  }

  test('ninguna pantalla declara un color literal', () {
    sinCoincidencias(RegExp(r'Color\(\s*0x|Color\.from'), 'Color literal');
  });

  /// Cuántas veces aparece [patron] en cada archivo que lo usa.
  Map<String, int> cuenta(RegExp patron) {
    final r = <String, int>{};
    for (final f in archivos) {
      final n = patron.allMatches(f.readAsStringSync()).length;
      if (n > 0) r[f.path.replaceAll('\\', '/')] = n;
    }
    return r;
  }

  test('ninguna pantalla lee un color de Colors', () {
    sinCoincidencias(
      RegExp(r'\bColors\.(?!transparent\b)'),
      'Color de Colors (usa un rol de context.paleta)',
    );
  });

  test('ninguna pantalla nueva lee un color crudo de ColoresCampo', () {
    final real = cuenta(RegExp(r'\bColoresCampo\.'));
    final nuevos = {
      for (final e in real.entries)
        if ((_deudaColoresCampo[e.key] ?? 0) < e.value) e.key: e.value,
    };
    final pagados = {
      for (final e in _deudaColoresCampo.entries)
        if ((real[e.key] ?? 0) < e.value) e.key: real[e.key] ?? 0,
    };
    expect(
      nuevos,
      isEmpty,
      reason:
          'ColoresCampo fuera de nucleo/ui (usa un rol de context.paleta): '
          '$nuevos',
    );
    expect(
      pagados,
      isEmpty,
      reason: 'Deuda pagada: baja la cuenta en _deudaColoresCampo: $pagados',
    );
    expect(
      _deudaColoresCampo.keys.toList(),
      [..._deudaColoresCampo.keys]..sort(),
    );
  });

  test('ninguna pantalla declara un radio literal', () {
    sinCoincidencias(
      RegExp(r'Radius\.(circular|all)\(\s*[0-9]'),
      'Radio literal',
    );
  });
}
