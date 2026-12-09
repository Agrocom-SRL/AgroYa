import 'dart:async';
import 'dart:io' show Platform;

import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/permisos/permisos_servicio.dart';
import 'package:agroya/nucleo/permisos/ubicacion_puntual.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Diferencia de píxeles que se tolera al comparar goldens fuera de la CI
/// (0,2 %). Los goldens oficiales los genera y compara exactos el job
/// `goldens-macos` (macOS arm64, ADR 0019). Otra Mac (por ejemplo, Intel)
/// difiere en unos pocos píxeles de sombras y fotos escaladas: hasta un
/// 0,11 % medido; el texto y el layout no cambian. La CI sigue comparando
/// exacto, así que esta tolerancia no deja pasar ninguna regresión a
/// `develop`.
const double toleranciaGoldenLocal = 0.002;

/// Configuración común de las pruebas: los permisos del sistema y la
/// ubicación no tienen canal de plataforma, así que arrancan concedidos y sin
/// lectura. Una prueba de permisos inyecta su propio `PermisosServicioFalso`.
/// Fuera de la CI, los goldens se comparan con [toleranciaGoldenLocal].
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
      tolerancia: toleranciaGoldenLocal,
    );
  }
  await pruebas();
}

/// Compara goldens como [LocalFileComparator], pero acepta una diferencia de
/// píxeles de hasta [tolerancia] (fracción de 0 a 1). Si la supera, deja las
/// imágenes de diferencia en `failures/` como siempre.
class ComparadorGoldenConTolerancia extends LocalFileComparator {
  ComparadorGoldenConTolerancia(
    super.archivoDePrueba, {
    required this.tolerancia,
  });

  final double tolerancia;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final resultado = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    try {
      if (resultado.passed || resultado.diffPercent <= tolerancia) {
        return true;
      }
      final error = await generateFailureOutput(resultado, golden, basedir);
      throw FlutterError(error);
    } finally {
      resultado.dispose();
    }
  }
}
