import 'package:agroya/nucleo/documentos/versiones_archivo.dart';

DateTime? _fecha(Object? v) => v is String ? DateTime.tryParse(v) : null;

/// Una versión de `VersionDeDocumento` (ADR 0073 de la API), igual en el
/// operador y en el cliente.
VersionDocumento? versionDocumentoDesdeJson(Object? j) {
  if (j is! Map) return null;
  final acciones = j['acciones'] is Map ? j['acciones'] as Map : const {};
  return VersionDocumento(
    id: (j['id'] as num).toInt(),
    estado: EstadoVersion.deCodigo(j['version'] ?? j['estado']),
    esVigente: j['es_vigente'] == true,
    esReemplazo: j['es_reemplazo'] == true,
    bytes: (j['bytes'] as num?)?.toInt() ?? 0,
    tipoArchivo: TipoArchivo.deCodigo(j['tipo_archivo']),
    puedeReemplazar: acciones['puede_reemplazar'] == true,
    puedeAnular: acciones['puede_anular'] == true,
    subidoEn: _fecha(j['subido_en']),
    venceEn: _fecha(j['vence_en']),
    motivoRechazo: j['motivo_rechazo'] as String?,
    urlMiniatura: j['url_miniatura'] as String?,
    urlMedia: j['url_media'] as String?,
  );
}
