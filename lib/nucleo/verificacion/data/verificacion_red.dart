import 'dart:typed_data';

import '../../../nucleo/api/marketplace_http.dart';
import '../domain/verificacion.dart';
import '../domain/verificacion_repositorio.dart';
import 'mapeo_verificacion.dart';

/// Verificación de identidad contra la API (`/api/verificacion`; las fotos
/// suben por `POST /api/verificacion/documentos`, ADR 0100 punto B.6). Las fotos
/// viajan solo por HTTPS en un `multipart` y no se guardan en el dispositivo.
class VerificacionRed implements VerificacionRepositorio {
  VerificacionRed(this._http);

  final MarketplaceHttp _http;

  static const _ruta = '/api/verificacion';

  @override
  Future<VerificacionIdentidad> ver() async =>
      verificacionDesdeJson(await _http.obtener(_ruta));

  @override
  Future<VerificacionIdentidad> subirSelfie(CapturaVerificacion captura) async {
    final cuerpo = await _http.subir(
      '$_ruta/documentos',
      // ISO 8601 con zona (UTC, «Z»): el servidor compara con su reloj.
      campos: {
        'tipo': TipoFotoVerificacion.selfie.codigo,
        'capturada_en': captura.capturadaEn.toUtc().toIso8601String(),
      },
      campoArchivo: 'archivo',
      bytes: captura.bytes,
    );
    return verificacionDesdeJson(cuerpo);
  }

  @override
  Future<VerificacionIdentidad> subirDocumento(
    CapturaVerificacion captura,
  ) async {
    final cuerpo = await _http.subir(
      '$_ruta/documentos',
      campos: {'tipo': captura.tipo.codigo},
      campoArchivo: 'archivo',
      bytes: captura.bytes,
      nombreArchivo: captura.nombreArchivo,
    );
    return verificacionDesdeJson(cuerpo);
  }

  @override
  Future<VerificacionIdentidad> anular(int versionId) async {
    await _http.borrar('$_ruta/documentos/$versionId');
    return ver();
  }

  @override
  Future<Uint8List?> vistaPrevia(String url) async =>
      Uint8List.fromList(await _http.descargar(url));
}
