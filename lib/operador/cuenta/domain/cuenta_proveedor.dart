import 'dart:typed_data';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;

/// Los tipos de documento que se piden al operador (`POST
/// /api/proveedores/documentos`): su selfie y las dos caras de su cédula de
/// identidad, las tres obligatorias y siempre como foto.
enum TipoDocumentoProveedor {
  selfie('selfie'),
  cedulaAnverso('cedula_anverso'),
  cedulaReverso('cedula_reverso');

  const TipoDocumentoProveedor(this.codigo);

  final String codigo;

  /// Toda foto de verificación sale de la cámara: nunca de la galería.
  bool get soloCamara => true;

  /// La selfie usa la cámara frontal; la cédula, la trasera.
  bool get esSelfie => this == selfie;

  static TipoDocumentoProveedor? deCodigo(String? codigo) {
    for (final t in values) {
      if (t.codigo == codigo) return t;
    }
    return null;
  }
}

enum EstadoDocumentoEnviado {
  enRevision,
  aprobado,
  rechazado,
  vencido;

  static EstadoDocumentoEnviado deCodigo(String? c) => switch (c) {
    'aprobado' => aprobado,
    'rechazado' => rechazado,
    'vencido' => vencido,
    _ => enRevision,
  };
}

/// Un documento que el servidor ya recibió. El archivo no se descarga.
class DocumentoEnviado {
  const DocumentoEnviado({
    required this.id,
    required this.tipo,
    required this.estado,
    this.venceEn,
    this.motivoRechazo,
    this.siguientePaso,
  });

  final int id;
  final TipoDocumentoProveedor tipo;
  final EstadoDocumentoEnviado estado;
  final DateTime? venceEn;
  final String? motivoRechazo;

  /// Lo que respondió la subida (`inicio`: ya no queda nada por subir).
  final SiguientePasoProveedor? siguientePaso;
}

/// Interruptor manual de la cuenta (`ocupado` y `en_trabajo` no reciben avisos).
enum Disponibilidad {
  disponible('disponible'),
  ocupado('ocupado'),
  enTrabajo('en_trabajo');

  const Disponibilidad(this.codigo);
  final String codigo;

  static Disponibilidad deCodigo(String? c) => switch (c) {
    'ocupado' => ocupado,
    'en_trabajo' => enTrabajo,
    _ => disponible,
  };
}

class EstadoDisponibilidad {
  const EstadoDisponibilidad({
    required this.valor,
    this.cambiadaEn,
    this.cambiadaPorPropia,
  });

  final Disponibilidad valor;
  final DateTime? cambiadaEn;

  /// `false` si la movió otra cuenta (el encargado de la empresa); `null` si
  /// nunca se movió.
  final bool? cambiadaPorPropia;

  /// «Tu empresa te marcó como ocupado»: la cambió otra cuenta y no estás
  /// disponible.
  bool get laCambioLaEmpresa =>
      cambiadaPorPropia == false && valor != Disponibilidad.disponible;
}

/// Qué sigue del registro (`siguiente_paso` de `GET /api/proveedores/mi`,
/// ADR 0046). Quien inicia sesión con el alta a medias continúa desde acá, sin
/// crear otra cuenta.
enum SiguientePasoProveedor {
  subirDocumentos('subir_documentos'),
  registrarDron('registrar_dron'),
  subirFotosDron('subir_fotos_dron'),
  inicio('inicio'),
  enRevision('en_revision'),
  corregir('corregir'),
  suspendido('suspendido'),
  baja('baja'),
  listo('listo');

  const SiguientePasoProveedor(this.codigo);
  final String codigo;

  /// `null` si el servidor manda un valor que esta versión no conoce: la app
  /// cae al estado de aprobación.
  static SiguientePasoProveedor? deCodigo(Object? codigo) {
    for (final p in values) {
      if (p.codigo == codigo) return p;
    }
    return null;
  }
}

/// Lo que `GET /api/proveedores/mi` dice de la cuenta.
class EstadoCuentaProveedor {
  const EstadoCuentaProveedor({
    required this.proveedorId,
    required this.aprobacion,
    required this.documentosFaltantes,
    required this.aptoParaOfertas,
    required this.disponibilidad,
    required this.disponibilidadEmpresa,
    this.motivo,
    this.siguientePaso,
    this.documentosPorSubir,
  });

  final int proveedorId;
  final EstadoAprobacion aprobacion;

  /// Motivo del último rechazo o suspensión.
  final String? motivo;
  final List<TipoDocumentoProveedor> documentosFaltantes;

  /// Lo que la persona todavía tiene que subir (`documentos_por_subir`): una
  /// foto enviada sale de acá aunque la oficina aún no la apruebe. `null` si
  /// el servidor no lo informó.
  final List<TipoDocumentoProveedor>? documentosPorSubir;

  /// Los pendientes de la persona: lo que el servidor dice que falta subir
  /// o, si no lo informó, los faltantes.
  List<TipoDocumentoProveedor> get pendientes =>
      documentosPorSubir ?? documentosFaltantes;

  /// Aprobado y con al menos un equipo apto.
  final bool aptoParaOfertas;
  final EstadoDisponibilidad disponibilidad;
  final EstadoDisponibilidad disponibilidadEmpresa;

  /// Qué sigue del registro según el servidor; `null` si no lo informó.
  final SiguientePasoProveedor? siguientePaso;

  /// Hay que corregir y reenviar a revisión (rechazado).
  bool get debeCorregir =>
      siguientePaso == SiguientePasoProveedor.corregir ||
      (siguientePaso == null && aprobacion == EstadoAprobacion.rechazado);

  /// Faltan documentos por subir (registro a medias).
  bool get debeSubirDocumentos =>
      siguientePaso == SiguientePasoProveedor.subirDocumentos ||
      (siguientePaso == null && pendientes.isNotEmpty);

  /// La pestaña Solicitudes lleva al inicio (el mapa de solicitudes) cuando la
  /// persona ya no tiene nada por hacer (ADR 0058): aprobada, o en revisión
  /// con todo subido (`siguiente_paso: en_revision`). Mientras le falte algo
  /// (documentos, dron, fotos, corregir tras un rechazo) o esté suspendida,
  /// ve el Estado de cuenta. El servidor decide el paso; ofertar lo frena el
  /// servidor (`puede_ofertar`, `403 cuenta_no_aprobada`).
  bool get puedeVerMapa =>
      aprobacion == EstadoAprobacion.aprobado ||
      siguientePaso == SiguientePasoProveedor.enRevision ||
      (siguientePaso == null &&
          aprobacion == EstadoAprobacion.pendiente &&
          pendientes.isEmpty);

  /// Aprobada: recibe los avisos de solicitudes nuevas.
  bool get aprobada => aprobacion == EstadoAprobacion.aprobado;
}

/// Un documento ya comprimido (<300 KB), solo en memoria hasta subirlo.
class DocumentoPorSubir {
  const DocumentoPorSubir({required this.tipo, required this.bytes});

  final TipoDocumentoProveedor tipo;
  final Uint8List bytes;
}

/// Estado de la cuenta del proveedor, sus documentos y su disponibilidad.
/// Requiere red: son trámites de alta y de operación en línea, sin outbox
/// (ADR 0024).
abstract interface class CuentaProveedorRepositorio {
  Future<EstadoCuentaProveedor> estado();

  Future<List<DocumentoEnviado>> documentos(int proveedorId);

  /// Sube un documento (HTTPS, multipart). Queda `en_revision`.
  Future<DocumentoEnviado> subirDocumento(
    int proveedorId,
    DocumentoPorSubir documento,
  );

  /// Tras un rechazo, vuelve a la cola de revisión.
  Future<void> reenviarARevision();

  Future<EstadoDisponibilidad> cambiarDisponibilidad(Disponibilidad valor);
}
