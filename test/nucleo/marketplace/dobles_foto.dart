// Dobles de prueba de las fotos: un selector que entrega una imagen de
// verdad (para que se pueda dibujar) y un compresor que no hace nada.

import 'dart:convert';
import 'dart:typed_data';

import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/evidencias/compresor_evidencia.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';

/// Un PNG verde de 8 x 8 píxeles.
final Uint8List fotoDePrueba = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAYAAADED76LAAAAFklEQVQYV2NkYGD4z0AEYBxVSF+FAP5FDvcfRYWgAAAAAElFTkSuQmCC',
);

class SelectorImagenFalso implements SelectorImagen {
  SelectorImagenFalso({this.cancela = false});

  /// Con `true`, la persona cierra el selector sin elegir.
  bool cancela;
  var llamadas = 0;

  /// Cuántas veces se pidió la cámara frontal (la selfie) y la galería.
  var selfies = 0;

  /// Con `true`, el dispositivo no tiene cámara (un simulador).
  bool sinCamara = false;

  /// Si no es `null`, toda captura lanza esto.
  Object? fallaCon;
  var galeria = 0;

  @override
  Future<Uint8List?> tomarFoto() async {
    if (sinCamara) throw const CamaraNoDisponible();
    if (fallaCon != null) throw fallaCon!;
    llamadas++;
    return cancela ? null : fotoDePrueba;
  }

  @override
  Future<Uint8List?> elegirDeGaleria() async {
    llamadas++;
    galeria++;
    return cancela ? null : fotoDePrueba;
  }

  @override
  Future<Uint8List?> tomarSelfie() async {
    if (sinCamara) throw const CamaraNoDisponible();
    if (fallaCon != null) throw fallaCon!;
    llamadas++;
    selfies++;
    return cancela ? null : fotoDePrueba;
  }
}

class CompresorFalso implements CompresorEvidencia {
  @override
  Future<Uint8List> comprimir(Uint8List bytesOriginales) async =>
      bytesOriginales;
}

PreparadorFoto preparadorDePrueba([SelectorImagen? selector]) =>
    PreparadorFoto(selector ?? SelectorImagenFalso(), CompresorFalso());
