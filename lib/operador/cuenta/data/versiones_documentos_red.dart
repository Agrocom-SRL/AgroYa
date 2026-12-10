import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';

/// `/api/proveedores/documentos/resumen`, `POST /api/proveedores/documentos`,
/// `DELETE /api/proveedores/documentos/{id}` y `/api/medios/limites`.
class VersionesDocumentosRed implements VersionesDocumentosRepositorio {
  VersionesDocumentosRed(this._http);

  final MarketplaceHttp _http;

  static DateTime? _fecha(Object? v) =>
      v is String ? DateTime.tryParse(v) : null;

  static VersionDocumento? version(Object? j) {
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
    );
  }

  /// Un requisito de un tipo que la app no conoce se ignora.
  static List<RequisitoDocumento> requisitos(Object? datos) => [
    for (final r in (datos as List? ?? const []))
      if (r is Map &&
          TipoDocumentoProveedor.deCodigo(r['tipo'] as String?) != null)
        RequisitoDocumento(
          tipo: TipoDocumentoProveedor.deCodigo(r['tipo'] as String?)!,
          pagina: (r['pagina'] as num?)?.toInt() ?? 1,
          obligatorio: r['obligatorio'] != false,
          puedeSubir: r['puede_subir'] == true,
          vigente: version(r['vigente']),
          reemplazoPendiente: version(r['reemplazo_pendiente']),
          reemplazoRechazado: version(r['reemplazo_rechazado']),
          versionActual: version(r['version_actual']),
        ),
  ];

  @override
  Future<List<RequisitoDocumento>> resumen(int proveedorId) async {
    final r = await _http.obtener(
      '/api/proveedores/documentos/resumen',
      query: {'sujeto_tipo': 'proveedor', 'sujeto_id': proveedorId},
    );
    return requisitos(r['data']);
  }

  @override
  Future<void> subir(
    int proveedorId,
    TipoDocumentoProveedor tipo,
    ArchivoPorSubir archivo,
  ) async {
    await _http.subir(
      '/api/proveedores/documentos',
      campos: {
        'sujeto_tipo': 'proveedor',
        'sujeto_id': proveedorId,
        'tipo': tipo.codigo,
      },
      campoArchivo: 'archivo',
      bytes: archivo.bytes,
      nombreArchivo: archivo.nombre,
    );
  }

  @override
  Future<List<RequisitoDocumento>> anular(int versionId) async {
    await _http.borrar('/api/proveedores/documentos/$versionId');
    // El contrato responde el resumen, pero `borrar` no lo devuelve: se relee
    // por el sujeto desde el cubit.
    return const [];
  }

  @override
  Future<LimitesDocumento> limites() async {
    final r = await _http.obtener('/api/medios/limites');
    final d = r['documentos'];
    if (d is! Map) return const LimitesDocumento();
    return LimitesDocumento(
      pesoMaximoBytes: ((d['peso_maximo_kb'] as num?)?.toInt() ?? 51200) * 1024,
      formatos: [
        for (final f in (d['formatos_documento'] as List? ?? const []))
          '$f'.toLowerCase(),
      ],
    );
  }
}
