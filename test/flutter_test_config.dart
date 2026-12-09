import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/permisos/permisos_servicio.dart';
import 'package:agroya/nucleo/permisos/ubicacion_puntual.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Diferencia por canal (de 0 a 255) a partir de la cual un píxel cuenta
/// como distinto al comparar goldens fuera de la CI.
const int umbralCanalGoldenLocal = 8;

/// Fracción de píxeles distintos (según [umbralCanalGoldenLocal]) que se
/// tolera al comparar goldens fuera de la CI: 0,3 %.
///
/// Los goldens oficiales los genera y los compara exactos el job
/// `goldens-macos` (macOS arm64, ADR 0019). Otra Mac, por ejemplo una Intel,
/// rasteriza distinto los desenfoques sobre fotos (un nivel de color en hasta
/// el 4,3 % de los píxeles) y algunas sombras (hasta el 0,27 % de los píxeles
/// con más de 8 niveles). El texto y el layout no cambian. Un cambio de UI
/// más chico que la tolerancia (un ícono, un borde) puede pasar en la Mac,
/// pero no llega a `develop`: la CI compara exacto.
const double toleranciaGoldenLocal = 0.003;

/// Configuración común de las pruebas: los permisos del sistema y la
/// ubicación no tienen canal de plataforma, así que arrancan concedidos y sin
/// lectura. Una prueba de permisos inyecta su propio `PermisosServicioFalso`.
/// Fuera de la CI (`CI` distinto de `true`), los goldens se comparan con
/// [ComparadorGoldenConTolerancia].
Future<void> testExecutable(FutureOr<void> Function() pruebas) async {
  PermisosServicio.instancia = PermisosServicioFalso(
    inicial: EstadoPermiso.concedido,
  );
  UbicacionPuntual.instancia = UbicacionPuntualFalsa();
  final comparador = goldenFileComparator;
  if (Platform.environment['CI'] != 'true' &&
      comparador is LocalFileComparator) {
    goldenFileComparator = ComparadorGoldenConTolerancia(
      comparador.basedir.resolve('prueba_test.dart'),
    );
  }
  await pruebas();
}

/// Compara goldens como [LocalFileComparator], pero acepta la diferencia de
/// render entre Macs: cuenta como distinto solo el píxel que cambia más de
/// [umbralCanal] niveles en algún canal y tolera hasta [tolerancia] de
/// píxeles distintos. Si la supera, deja las imágenes de diferencia en
/// `failures/` como siempre.
class ComparadorGoldenConTolerancia extends LocalFileComparator {
  ComparadorGoldenConTolerancia(
    super.archivoDePrueba, {
    this.umbralCanal = umbralCanalGoldenLocal,
    this.tolerancia = toleranciaGoldenLocal,
  });

  final int umbralCanal;
  final double tolerancia;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final bytesGolden = Uint8List.fromList(await getGoldenBytes(golden));
    final resultado = await GoldenFileComparator.compareLists(
      imageBytes,
      bytesGolden,
    );
    try {
      if (resultado.passed) return true;
      final distintos = await _fraccionDistinta(imageBytes, bytesGolden);
      if (distintos != null && distintos <= tolerancia) return true;
      final error = await generateFailureOutput(resultado, golden, basedir);
      throw FlutterError(error);
    } finally {
      resultado.dispose();
    }
  }

  /// Fracción de píxeles que cambian más de [umbralCanal] en algún canal, o
  /// `null` si las imágenes no tienen el mismo tamaño.
  Future<double?> _fraccionDistinta(Uint8List a, Uint8List b) async {
    final rgbaA = await _rgba(a);
    final rgbaB = await _rgba(b);
    if (rgbaA == null || rgbaB == null) return null;
    final (ancho: anchoA, alto: altoA, datos: datosA) = rgbaA;
    final (ancho: anchoB, alto: altoB, datos: datosB) = rgbaB;
    if (anchoA != anchoB || altoA != altoB) return null;
    var distintos = 0;
    for (var i = 0; i < datosA.length; i += 4) {
      for (var c = 0; c < 4; c++) {
        if ((datosA[i + c] - datosB[i + c]).abs() > umbralCanal) {
          distintos++;
          break;
        }
      }
    }
    return distintos / (anchoA * altoA);
  }

  Future<({int ancho, int alto, Uint8List datos})?> _rgba(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final cuadro = await codec.getNextFrame();
    final imagen = cuadro.image;
    final bytes = await imagen.toByteData(format: ui.ImageByteFormat.rawRgba);
    final resultado = bytes == null
        ? null
        : (
            ancho: imagen.width,
            alto: imagen.height,
            datos: bytes.buffer.asUint8List(),
          );
    imagen.dispose();
    codec.dispose();
    return resultado;
  }
}
