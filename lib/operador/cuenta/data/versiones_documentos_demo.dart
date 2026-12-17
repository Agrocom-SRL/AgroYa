import 'dart:typed_data';

import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';

/// En memoria (modo demo y pruebas).
class VersionesDocumentosDemo implements VersionesDocumentosRepositorio {
  VersionesDocumentosDemo({List<RequisitoDocumento>? requisitos})
    : _requisitos = [...?requisitos];

  List<RequisitoDocumento> _requisitos;

  /// Lo que se subió (tipo y nombre), para que las pruebas lo vean.
  final List<(TipoDocumentoProveedor, String)> subidos = [];

  /// Nombres de archivo cuya subida falla una vez.
  final Set<String> fallan = {};

  List<int> anulados = [];

  @override
  Future<List<RequisitoDocumento>> resumen(int proveedorId) async =>
      List.of(_requisitos);

  @override
  Future<void> subir(
    int proveedorId,
    TipoDocumentoProveedor tipo,
    ArchivoPorSubir archivo,
  ) async {
    if (fallan.remove(archivo.nombre)) throw StateError('falla');
    subidos.add((tipo, archivo.nombre));
    _requisitos = [
      for (final r in _requisitos)
        if (r.tipo != tipo)
          r
        else if (r.vigente != null)
          RequisitoDocumento(
            tipo: r.tipo,
            pagina: r.pagina,
            obligatorio: r.obligatorio,
            puedeSubir: r.puedeSubir,
            vigente: r.vigente,
            reemplazoPendiente: VersionDocumento(
              id: 900 + subidos.length,
              estado: EstadoVersion.pendienteVerificacion,
              esVigente: false,
              esReemplazo: true,
              bytes: archivo.bytes.length,
              tipoArchivo: archivo.extension == 'pdf'
                  ? TipoArchivo.pdf
                  : TipoArchivo.imagen,
              puedeReemplazar: true,
              puedeAnular: true,
            ),
            versionActual: r.vigente,
          )
        else
          r,
    ];
  }

  @override
  Future<List<RequisitoDocumento>> anular(int versionId) async {
    anulados.add(versionId);
    _requisitos = [
      for (final r in _requisitos)
        if (r.reemplazoPendiente?.id == versionId)
          RequisitoDocumento(
            tipo: r.tipo,
            pagina: r.pagina,
            obligatorio: r.obligatorio,
            puedeSubir: r.puedeSubir,
            vigente: r.vigente,
            versionActual: r.vigente,
          )
        else
          r,
    ];
    return List.of(_requisitos);
  }

  @override
  Future<LimitesDocumento> limites() async => const LimitesDocumento();

  /// Vistas previas por URL, para las pruebas; sin ella, no hay imagen.
  final Map<String, Uint8List> vistas = {};

  @override
  Future<Uint8List?> vistaPrevia(String url) async => vistas[url];
}
