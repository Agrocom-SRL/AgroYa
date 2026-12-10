import 'dart:typed_data';

import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart'
    show TipoDocumentoProveedor;

/// Estado de una versión de documento (ADR 0073 de la API). La app solo lo
/// muestra: el servidor decide qué versión vale y qué se puede hacer.
enum EstadoVersion {
  pendienteVerificacion,
  aprobado,
  rechazado,
  vencido,
  otro;

  static EstadoVersion deCodigo(Object? c) => switch (c) {
    'pendiente_verificacion' || 'en_revision' => pendienteVerificacion,
    'aprobado' => aprobado,
    'rechazado' => rechazado,
    'vencido' => vencido,
    _ => otro,
  };
}

enum TipoArchivo {
  imagen,
  pdf,
  otro;

  static TipoArchivo deCodigo(Object? c) => switch (c) {
    'imagen' => imagen,
    'pdf' => pdf,
    _ => otro,
  };
}

/// Un archivo subido de un requisito. `puedeReemplazar` y `puedeAnular` vienen
/// del servidor (`acciones`).
class VersionDocumento {
  const VersionDocumento({
    required this.id,
    required this.estado,
    required this.esVigente,
    required this.esReemplazo,
    required this.bytes,
    required this.tipoArchivo,
    required this.puedeReemplazar,
    required this.puedeAnular,
    this.subidoEn,
    this.motivoRechazo,
    this.urlMiniatura,
    this.venceEn,
  });

  final int id;
  final EstadoVersion estado;
  final bool esVigente;

  /// Pide reemplazar a la vigente, que sigue valiendo hasta que se apruebe.
  final bool esReemplazo;
  final int bytes;
  final TipoArchivo tipoArchivo;
  final bool puedeReemplazar;
  final bool puedeAnular;
  final DateTime? subidoEn;
  final DateTime? venceEn;
  final String? motivoRechazo;

  /// URL relativa y firmada de corta vida; `null` si no hay vista previa.
  final String? urlMiniatura;
}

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

/// Un archivo elegido, en memoria hasta subirlo.
class ArchivoPorSubir {
  const ArchivoPorSubir({required this.nombre, required this.bytes});

  final String nombre;
  final Uint8List bytes;

  String get extension {
    final i = nombre.lastIndexOf('.');
    return i < 0 ? '' : nombre.substring(i + 1).toLowerCase();
  }
}

/// Por qué la app rechaza un archivo antes de subirlo (solo para dar un
/// mensaje claro; el límite real lo pone el servidor).
enum ProblemaArchivo { muyPesado, formatoNoAdmitido, vacio }

/// Límites de `GET /api/medios/limites` (`documentos`): 50 MB y las imágenes
/// del contrato más PDF.
class LimitesDocumento {
  const LimitesDocumento({
    this.pesoMaximoBytes = 51200 * 1024,
    this.formatos = formatosPorDefecto,
  });

  static const formatosPorDefecto = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
    'heif',
    'avif',
    'gif',
    'pdf',
  ];

  final int pesoMaximoBytes;
  final List<String> formatos;

  ProblemaArchivo? validar(ArchivoPorSubir archivo) {
    if (archivo.bytes.isEmpty) return ProblemaArchivo.vacio;
    if (archivo.bytes.length > pesoMaximoBytes) {
      return ProblemaArchivo.muyPesado;
    }
    if (!formatos.contains(archivo.extension)) {
      return ProblemaArchivo.formatoNoAdmitido;
    }
    return null;
  }

  int get pesoMaximoMb => pesoMaximoBytes ~/ (1024 * 1024);
}

/// Elige varios archivos del dispositivo.
abstract interface class SelectorArchivos {
  /// Vacío si la persona canceló.
  Future<List<ArchivoPorSubir>> elegirVarios();
}

/// Documentos con versiones (ADR 0073 de la API, ADR 0043 de la app).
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
}
