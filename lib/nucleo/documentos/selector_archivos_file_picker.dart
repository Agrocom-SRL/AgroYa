import 'package:file_picker/file_picker.dart';

import 'package:agroya/nucleo/documentos/versiones_archivo.dart';

/// Elige imágenes y PDF con el selector del sistema (`file_picker`; no pide
/// permisos propios). Solo ofrece los formatos del contrato y lee los bytes en
/// memoria: el archivo no se copia a disco por la app (ADR 0043).
class SelectorArchivosSistema implements SelectorArchivos {
  @override
  Future<List<ArchivoPorSubir>> elegirVarios({bool varios = true}) async {
    const formatos = LimitesDocumento.formatosPorDefecto;
    final List<PlatformFile> elegidos;
    if (varios) {
      elegidos = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: formatos,
      );
    } else {
      final uno = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: formatos,
      );
      elegidos = [?uno];
    }
    return [
      for (final f in elegidos)
        ArchivoPorSubir(nombre: f.name, bytes: await f.readAsBytes()),
    ];
  }
}
