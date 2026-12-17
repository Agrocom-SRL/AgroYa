import 'dart:typed_data';

import 'package:agroya/nucleo/documentos/versiones_archivo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart'
    show TipoDocumentoProveedor;

export 'package:agroya/nucleo/documentos/versiones_archivo.dart';

/// Un requisito (tipo y página) con sus versiones.
class RequisitoDocumento {
  const RequisitoDocumento({
    required this.tipo,
    required this.pagina,
    required this.obligatorio,
    required this.puedeSubir,
    this.vigente,
    this.reemplazoPendiente,
    this.reemplazoRechazado,
    this.versionActual,
  });

  final TipoDocumentoProveedor tipo;
  final int pagina;
  final bool obligatorio;
  final bool puedeSubir;
  final VersionDocumento? vigente;
  final VersionDocumento? reemplazoPendiente;
  final VersionDocumento? reemplazoRechazado;

  /// Lo que se muestra: la vigente o, sin vigente, la sin revisar o rechazada.
  final VersionDocumento? versionActual;

  bool get tieneReemplazoEnEspera => reemplazoPendiente != null;
}

/// Documentos por requisito con su versión y su vista previa (ADR 0073 de la
/// API, ADR 0043 de la app). Lo consume «Mis documentos».
abstract interface class VersionesDocumentosRepositorio {
  Future<List<RequisitoDocumento>> resumen(int proveedorId);

  /// Sube UN archivo; cada archivo es una petición independiente.
  Future<void> subir(
    int proveedorId,
    TipoDocumentoProveedor tipo,
    ArchivoPorSubir archivo,
  );

  /// Anula una versión sin revisar y devuelve el resumen actualizado.
  Future<List<RequisitoDocumento>> anular(int versionId);

  Future<LimitesDocumento> limites();

  /// Descarga la vista previa de una versión (la miniatura o la media) por
  /// su URL firmada. Vive solo en memoria; `null` si no hay vista previa.
  Future<Uint8List?> vistaPrevia(String url);
}
