import 'dart:typed_data';

import '../../camara/selector_imagen.dart';
import '../../marketplace/foto_preparador.dart';
import '../domain/soporte.dart';

/// Por qué no se pudo agregar una captura.
enum FalloCaptura {
  /// La foto no baja del tope de peso ni comprimida.
  muyPesada,

  /// El sistema negó la cámara.
  sinPermiso,

  /// Este aparato no tiene cámara.
  sinCamara,

  /// Ya hay el máximo que admite el servidor.
  llenas,

  otro,
}

/// Las capturas que la persona va a adjuntar: las elige con el selector
/// común (cámara o galería), quedan comprimidas por debajo del peso que
/// dice el servidor y no pasan del máximo de capturas por ticket.
class CapturasPendientes {
  const CapturasPendientes({
    this.imagenes = const [],
    this.limites = const LimitesCapturas(),
    this.fallo,
  });

  final List<Uint8List> imagenes;
  final LimitesCapturas limites;
  final FalloCaptura? fallo;

  bool get llenas => imagenes.length >= limites.maximo;

  CapturasPendientes copiar({
    List<Uint8List>? imagenes,
    LimitesCapturas? limites,
    FalloCaptura? Function()? fallo,
  }) => CapturasPendientes(
    imagenes: imagenes ?? this.imagenes,
    limites: limites ?? this.limites,
    fallo: fallo != null ? fallo() : this.fallo,
  );

  /// Pide una foto al [preparador] y la suma. Devuelve las capturas nuevas;
  /// si la persona cancela, las mismas.
  Future<CapturasPendientes> agregar(
    PreparadorFoto preparador,
    OrigenFoto origen,
  ) async {
    if (llenas) return copiar(fallo: () => FalloCaptura.llenas);
    try {
      final bytes = await preparador.preparar(origen);
      if (bytes == null) return copiar(fallo: () => null);
      return copiar(imagenes: [...imagenes, bytes], fallo: () => null);
    } on FotoMuyPesada {
      return copiar(fallo: () => FalloCaptura.muyPesada);
    } on PermisoCamaraDenegado {
      return copiar(fallo: () => FalloCaptura.sinPermiso);
    } on CamaraNoDisponible {
      return copiar(fallo: () => FalloCaptura.sinCamara);
    } on Object {
      return copiar(fallo: () => FalloCaptura.otro);
    }
  }

  CapturasPendientes quitar(int indice) => copiar(
    imagenes: [
      for (var i = 0; i < imagenes.length; i++)
        if (i != indice) imagenes[i],
    ],
    fallo: () => null,
  );
}
