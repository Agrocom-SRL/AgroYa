// Prueba de humo de `bin/bump-version.sh` (ADR 0007): sube major, minor y
// patch, el versionCode siempre crece en uno, la salida no lleva prefijo `v`
// y una versión mal formada falla sin tocar el archivo. Corre el script real
// con bash sobre un pubspec.yaml temporal.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = File('bin/bump-version.sh').absolute.path;
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('bump_version_'));
  tearDown(() => dir.deleteSync(recursive: true));

  File pubspec(String version) =>
      File('${dir.path}/pubspec.yaml')..writeAsStringSync(
        'name: agroya\n'
        'version: $version\n'
        'environment:\n'
        '  sdk: ^3.11.1\n'
        '# version: 9.9.9+9 en un comentario no se toca\n',
      );

  ProcessResult subir(String tipo) =>
      Process.runSync('bash', [script, tipo], workingDirectory: dir.path);

  String versionEn(File archivo) => RegExp(
    r'^version: (.+)$',
    multiLine: true,
  ).firstMatch(archivo.readAsStringSync())!.group(1)!;

  for (final (tipo, antes, despues) in [
    ('major', '1.4.2+17', '2.0.0+18'),
    ('minor', '1.4.2+17', '1.5.0+18'),
    ('patch', '1.4.2+17', '1.4.3+18'),
  ]) {
    test('$tipo: $antes -> $despues', () {
      final archivo = pubspec(antes);
      final r = subir(tipo);
      expect(r.exitCode, 0, reason: '${r.stderr}');
      expect((r.stdout as String).trim(), despues);
      expect(versionEn(archivo), despues);
      expect(
        archivo.readAsStringSync(),
        contains('# version: 9.9.9+9 en un comentario no se toca'),
      );
    });
  }

  test('el versionCode crece en cada subida y nunca se repite', () {
    final archivo = pubspec('0.1.0+1');
    final codigos = <int>[];
    for (final tipo in ['patch', 'minor', 'patch', 'major']) {
      final r = subir(tipo);
      expect(r.exitCode, 0, reason: '${r.stderr}');
      codigos.add(int.parse(versionEn(archivo).split('+').last));
    }
    expect(codigos, [2, 3, 4, 5]);
    expect(versionEn(archivo), '1.0.0+5');
  });

  test('un tipo desconocido falla', () {
    pubspec('1.0.0+1');
    expect(subir('mayor').exitCode, isNot(0));
  });

  test('una versión sin versionCode falla y no toca el archivo', () {
    final archivo = pubspec('1.0.0');
    final r = subir('patch');
    expect(r.exitCode, isNot(0));
    expect(versionEn(archivo), '1.0.0');
  });
}
