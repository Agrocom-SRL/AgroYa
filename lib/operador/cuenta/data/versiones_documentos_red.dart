import 'dart:typed_data';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/documentos/mapeo_versiones.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';

/// `/api/proveedores/documentos/resumen`, `POST /api/proveedores/documentos`,
/// `DELETE /api/proveedores/documentos/{id}` y `/api/medios/limites`.
class VersionesDocumentosRed implements VersionesDocumentosRepositorio {
  VersionesDocumentosRed(this._http);

  final MarketplaceHttp _http;

  static VersionDocumento? version(Object? j) => versionDocumentoDesdeJson(j);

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
  Future<Uint8List?> vistaPrevia(String url) async =>
      Uint8List.fromList(await _http.descargar(url));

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
