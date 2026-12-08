import 'dart:io';

import 'package:agroya/operador/di/retiro_base_local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;

  setUp(() {
    SharedPreferences.setMockInitialValues({'preferencias_tema': 'dark'});
    dir = Directory.systemTemp.createTempSync('retiro_base_');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('borra la base vieja y sus archivos, y deja lo demás', () async {
    for (final nombre in ['agroya.sqlite', 'agroya.sqlite-wal', 'otro.txt']) {
      File('${dir.path}/$nombre').writeAsStringSync('x');
    }

    await retirarBaseLocalVieja(carpeta: () async => dir);

    expect(File('${dir.path}/agroya.sqlite').existsSync(), isFalse);
    expect(File('${dir.path}/agroya.sqlite-wal').existsSync(), isFalse);
    expect(File('${dir.path}/otro.txt').existsSync(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(claveBaseLocalRetirada), isTrue);
    expect(prefs.getString('preferencias_tema'), 'dark');
  });

  test('corre una sola vez', () async {
    await retirarBaseLocalVieja(carpeta: () async => dir);
    File('${dir.path}/agroya.sqlite').writeAsStringSync('x');

    await retirarBaseLocalVieja(carpeta: () async => dir);

    expect(File('${dir.path}/agroya.sqlite').existsSync(), isTrue);
  });

  test('un fallo no se propaga y se reintenta después', () async {
    await retirarBaseLocalVieja(
      carpeta: () async => throw const FileSystemException('sin acceso'),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(claveBaseLocalRetirada), isNull);
  });
}
