import 'dart:typed_data';

import 'verificacion.dart';

/// Verificación de identidad del cliente (selfie y documento). Todo es en
/// línea: sin red no se encola nada.
abstract interface class VerificacionRepositorio {
  /// `GET /api/verificacion`.
  Future<VerificacionIdentidad> ver();

  /// `PUT /api/verificacion/selfie`. Con [CapturaVerificacion.capturadaEn]
  /// del instante de la captura; el servidor rechaza una de hace más de
  /// 10 minutos. Devuelve la verificación actualizada.
  Future<VerificacionIdentidad> subirSelfie(CapturaVerificacion captura);

  /// `PUT /api/verificacion/documento` con `tipo` (`cedula_anverso` o
  /// `cedula_reverso`, el de la captura): una llamada por cada lado. Devuelve
  /// la verificación actualizada.
  Future<VerificacionIdentidad> subirDocumento(CapturaVerificacion captura);

  /// `DELETE /api/verificacion/documentos/{id}`: anula una foto que nadie
  /// revisó. Devuelve la verificación actualizada.
  Future<VerificacionIdentidad> anular(int versionId);

  /// Descarga a memoria la vista previa de una versión (`url_miniatura` o
  /// `url_media`, firmadas y de corta vida). Nada se guarda en disco.
  Future<Uint8List?> vistaPrevia(String url);
}
