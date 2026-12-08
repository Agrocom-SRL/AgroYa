// El selector de imagen real: la copia temporal de la cámara se borra del
// teléfono apenas se lee (también si la lectura falla), la de la galería no se
// toca y los fallos del sistema se traducen.

import 'dart:io';
import 'dart:typed_data';

import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

/// Una foto cuya lectura falla (disco lleno, archivo corrupto).
class _XFileQueFalla extends XFile {
  _XFileQueFalla(super.path);

  @override
  Future<Uint8List> readAsBytes() => Future.error(const FileSystemException());
}

void main() {
  late Directory carpeta;

  setUp(() => carpeta = Directory.systemTemp.createTempSync('selector_'));
  tearDown(() => carpeta.deleteSync(recursive: true));

  File crear(String nombre) =>
      File('${carpeta.path}/$nombre')..writeAsBytesSync([1, 2, 3]);

  test('la selfie usa la cámara frontal y borra la copia temporal', () async {
    final archivo = crear('selfie.jpg');
    ImageSource? fuente;
    CameraDevice? camara;
    final selector = SelectorImagenImagePicker(
      elegir: (f, c) async {
        fuente = f;
        camara = c;
        return XFile(archivo.path);
      },
    );
    final bytes = await selector.tomarSelfie();
    expect(bytes, [1, 2, 3]);
    expect(fuente, ImageSource.camera);
    expect(camara, CameraDevice.front);
    expect(archivo.existsSync(), isFalse);
  });

  test('la foto de la cámara trasera también se borra', () async {
    final archivo = crear('documento.jpg');
    final selector = SelectorImagenImagePicker(
      elegir: (f, c) async {
        expect(c, CameraDevice.rear);
        return XFile(archivo.path);
      },
    );
    expect(await selector.tomarFoto(), [1, 2, 3]);
    expect(archivo.existsSync(), isFalse);
  });

  test('si la lectura falla, la copia temporal se borra igual', () async {
    final archivo = crear('rota.jpg');
    final selector = SelectorImagenImagePicker(
      elegir: (f, c) async => _XFileQueFalla(archivo.path),
    );
    await expectLater(
      selector.tomarSelfie(),
      throwsA(isA<FileSystemException>()),
    );
    expect(archivo.existsSync(), isFalse);
  });

  test('la galería no es nuestra: no se borra', () async {
    final archivo = crear('galeria.jpg');
    final selector = SelectorImagenImagePicker(
      elegir: (f, c) async => XFile(archivo.path),
    );
    expect(await selector.elegirDeGaleria(), [1, 2, 3]);
    expect(archivo.existsSync(), isTrue);
  });

  test('cancelar devuelve null', () async {
    final selector = SelectorImagenImagePicker(elegir: (f, c) async => null);
    expect(await selector.tomarSelfie(), isNull);
  });

  test('el permiso negado y la falta de cámara se traducen', () async {
    final negado = SelectorImagenImagePicker(
      elegir: (f, c) async =>
          throw PlatformException(code: 'camera_access_denied'),
    );
    await expectLater(
      negado.tomarSelfie(),
      throwsA(isA<PermisoCamaraDenegado>()),
    );
    final sinCamara = SelectorImagenImagePicker(
      elegir: (f, c) async =>
          throw PlatformException(code: 'no_available_camera'),
    );
    await expectLater(
      sinCamara.tomarFoto(),
      throwsA(isA<CamaraNoDisponible>()),
    );
  });
}
