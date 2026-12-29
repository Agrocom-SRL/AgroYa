// En las apps solo hay cliente y operador (ADR 0069): los textos visibles y
// las fichas de tienda no nombran encargado, proveedor, titular, integrante,
// vinculado ni tercero. Se miran los VALORES del ARB (las claves y los nombres
// de los huecos son internos).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _prohibido = RegExp(
  r'encargad[oa]s?|proveedor(?:a|es|as)?|titular(?:es)?|integrantes?|'
  r'vinculad[oa]s?|tercer[oa]s?|due[nñ]os? de drones|'
  r'operador(?:es)? independientes?',
  caseSensitive: false,
);

/// Usos permitidos: clave o ruta → fragmento exacto que se ignora.
const _excepciones = <String, String>{
  // Daño causado a otras personas: no es un tipo de cuenta.
  'problemaMotivoDanoCultivos': 'Daño a cultivos o a terceros',
  'reclamoMotivoDanoACultivosOTerceros': 'Daño a cultivos o a terceros',
  // El titular de la plataforma, en lo legal, es Agrocom.
  'acercaDescripcionCliente': 'Agrocom es el titular',
  'acercaDescripcionOperador': 'Agrocom es el titular',
  // Privacidad: datos de personas ajenas a la conversación.
  'moderacionMotivoDatosDeTerceros': 'Datos de terceros',
  // El encargado del CAMPO del cliente sí existe.
  'fastlane/metadata/android-cliente/es-419/full_description.txt':
      'el dueño del campo o su encargado',
};

List<String> _usos(String origen, String texto) {
  var limpio = texto.replaceAll(RegExp(r'\{\w+\}'), '');
  final permitido = _excepciones[origen];
  if (permitido != null) limpio = limpio.replaceAll(permitido, '');
  return [for (final m in _prohibido.allMatches(limpio)) '$origen: «${m[0]}»'];
}

Map<String, String> _textos() {
  final arb = jsonDecode(File('lib/l10n/app_es.arb').readAsStringSync()) as Map;
  return {
    for (final e in arb.entries)
      if (!(e.key as String).startsWith('@'))
        e.key as String: e.value as String,
    for (final f in Directory('fastlane/metadata').listSync(recursive: true))
      if (f is File && f.path.endsWith('.txt'))
        f.path.replaceAll(r'\', '/'): f.readAsStringSync(),
  };
}

void main() {
  test('ni el ARB ni las fichas de tienda nombran vínculos', () {
    final textos = _textos();
    expect(textos.length, greaterThan(500));
    final usos = [for (final e in textos.entries) ..._usos(e.key, e.value)];
    expect(usos, isEmpty, reason: usos.join('\n'));
  });

  test('cada excepción sigue en uso', () {
    final textos = _textos();
    for (final e in _excepciones.entries) {
      expect(textos[e.key], contains(e.value), reason: e.key);
    }
  });

  test('el detector reconoce lo retirado y deja pasar lo correcto', () {
    bool hay(String t) => _usos('x', t).isNotEmpty;
    expect(hay('Tu encargado está ocupado'), isTrue);
    expect(hay('Buscando proveedor'), isTrue);
    expect(hay('Solo el titular'), isTrue);
    expect(hay('Operadores vinculados'), isTrue);
    expect(hay('operadores independientes y dueños de drones'), isTrue);
    expect(hay('{proveedor} te ofrece un precio'), isFalse);
    expect(hay('Operador asignado'), isFalse);
  });
}
