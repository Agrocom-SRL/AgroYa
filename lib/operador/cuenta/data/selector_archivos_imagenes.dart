import 'package:image_picker/image_picker.dart';

import 'package:agroya/operador/cuenta/domain/versiones_documento.dart';

/// Elige varias imágenes de la galería con `image_picker` (ya es dependencia).
/// Los PDF quedan pendientes de un selector de archivos (ADR 0043).
class SelectorArchivosImagenes implements SelectorArchivos {
  @override
  Future<List<ArchivoPorSubir>> elegirVarios() async {
    final elegidos = await ImagePicker().pickMultiImage(
      requestFullMetadata: false,
    );
    return [
      for (final x in elegidos)
        ArchivoPorSubir(nombre: x.name, bytes: await x.readAsBytes()),
    ];
  }
}
