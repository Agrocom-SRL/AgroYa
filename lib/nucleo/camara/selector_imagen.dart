import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

/// Elige una imagen con la cámara o desde la galería. Sirve para las fotos
/// del dron, que el operador puede ya tener guardadas; las fotos de avance del
/// lote siguen saliendo de `SelectorFoto` (siempre cámara).
/// El sistema negó el permiso de la cámara (iOS: `camera_access_denied`). Quien
/// captura lo traduce a «denegado» y guía a los ajustes (ADR 0026).
class PermisoCamaraDenegado implements Exception {
  const PermisoCamaraDenegado();
}

/// El dispositivo no tiene cámara (un simulador): no hay nada que permitir.
class CamaraNoDisponible implements Exception {
  const CamaraNoDisponible();
}

/// La cámara o el sistema fallaron de un modo que la persona no puede
/// corregir con un permiso (un `PlatformException` de otro código, un archivo
/// ilegible o la compresión nativa que revienta). [causa] es el error original,
/// solo para el diagnóstico.
class FotoNoProcesable implements Exception {
  const FotoNoProcesable(this.causa);

  final Object causa;

  @override
  String toString() => 'FotoNoProcesable(${causa.runtimeType})';
}

/// El sistema negó el acceso a las fotos (iOS: `photo_access_denied`). Es un
/// [FotoNoProcesable] para que quien no lo distingue lo trate como tal.
class PermisoGaleriaDenegado extends FotoNoProcesable {
  const PermisoGaleriaDenegado(super.causa);
}

abstract class SelectorImagen {
  /// `null` si la persona canceló.
  Future<Uint8List?> tomarFoto();

  Future<Uint8List?> elegirDeGaleria();

  /// La selfie: solo cámara y cámara frontal, sin salida a la galería.
  Future<Uint8List?> tomarSelfie();
}

/// Elige foto con `image_picker`. [elegir] se inyecta solo en pruebas.
class SelectorImagenImagePicker implements SelectorImagen {
  SelectorImagenImagePicker({
    Future<XFile?> Function(ImageSource fuente, CameraDevice camara)? elegir,
  }) : _elegir =
           elegir ??
           ((fuente, camara) => ImagePicker().pickImage(
             source: fuente,
             preferredCameraDevice: camara,
           ));

  final Future<XFile?> Function(ImageSource fuente, CameraDevice camara)
  _elegir;

  Future<Uint8List?> _de(
    ImageSource fuente, {
    CameraDevice camara = CameraDevice.rear,
  }) async {
    try {
      final archivo = await _elegir(fuente, camara);
      if (archivo == null) return null;
      try {
        return await archivo.readAsBytes();
      } finally {
        // La captura de la cámara es una copia temporal: ya está en memoria
        // (o no se pudo leer), no debe quedar en el caché del teléfono.
        if (fuente == ImageSource.camera) await _borrar(archivo.path);
      }
    } on PlatformException catch (e) {
      if (e.code == 'camera_access_denied') throw const PermisoCamaraDenegado();
      if (e.code == 'no_available_camera') throw const CamaraNoDisponible();
      if (e.code == 'photo_access_denied') throw PermisoGaleriaDenegado(e);
      throw FotoNoProcesable(e);
    } on FileSystemException catch (e) {
      throw FotoNoProcesable(e);
    }
  }

  static Future<void> _borrar(String ruta) async {
    try {
      await File(ruta).delete();
    } on FileSystemException {
      // Ya no está: nada que limpiar.
    }
  }

  @override
  Future<Uint8List?> tomarFoto() => _de(ImageSource.camera);

  @override
  Future<Uint8List?> tomarSelfie() =>
      _de(ImageSource.camera, camara: CameraDevice.front);

  @override
  Future<Uint8List?> elegirDeGaleria() => _de(ImageSource.gallery);
}
