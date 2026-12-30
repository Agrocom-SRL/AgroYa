// Las cuentas de cliente y de operador son solo de personas (ADR 0068): no
// vuelven la empresa, la razón social ni el NIT a los textos visibles ni al
// código de las apps. Los datos de la titular no pasan por aquí.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _prohibido = [
  RegExp(
    r'empresa|raz[oó]n[ _]?social|documento_?fiscal',
    caseSensitive: false,
  ),
  RegExp(r'\bNIT\b'),
];

/// Líneas permitidas: `ruta` → texto que debe contener la línea. Solo para lo
/// que no habla de los usuarios (por ejemplo, la empresa titular).
const _excepciones = <String, List<String>>{};

Iterable<File> _archivos() sync* {
  yield File('ios/Runner/Info.plist');
  yield File('lib/l10n/app_es.arb');
  for (final raiz in ['lib', 'fastlane/metadata', 'android/app/src']) {
    for (final f in Directory(raiz).listSync(recursive: true)) {
      if (f is File && RegExp(r'\.(dart|txt|xml)$').hasMatch(f.path)) yield f;
    }
  }
}

void main() {
  test('ni empresa, razón social ni NIT en textos y modelos', () {
    final hallazgos = <String>[];
    for (final archivo in _archivos()) {
      final ruta = archivo.path.replaceAll(r'\', '/');
      final lineas = archivo.readAsLinesSync();
      for (var i = 0; i < lineas.length; i++) {
        final linea = lineas[i];
        if (!_prohibido.any((r) => r.hasMatch(linea))) continue;
        if ((_excepciones[ruta] ?? const []).any(linea.contains)) continue;
        hallazgos.add('$ruta:${i + 1}: ${linea.trim()}');
      }
    }
    expect(hallazgos, isEmpty, reason: hallazgos.join('\n'));
  });
}
