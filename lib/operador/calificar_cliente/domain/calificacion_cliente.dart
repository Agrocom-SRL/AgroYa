/// La calificación que el proveedor escribió sobre el cliente de un trabajo
/// (`Calificacion` del contrato). Se escribe una vez y no se edita.
class CalificacionDada {
  const CalificacionDada({
    required this.estrellas,
    required this.etiquetas,
    this.comentario,
    this.creadaEn,
  });

  /// De 1 a 5.
  final int estrellas;

  /// Códigos del catálogo del servidor.
  final List<String> etiquetas;
  final String? comentario;
  final DateTime? creadaEn;
}

/// Lo que el servidor dice de la calificación al cliente de un trabajo
/// (`GET /api/solicitudes/{id}/calificar-cliente`, esquema
/// `CalificacionesDelServicio`): si se puede calificar, hasta cuándo, qué
/// etiquetas ofrece y la calificación ya dada. La app no calcula el plazo ni
/// el catálogo: muestra lo que llega.
class EstadoCalificacionCliente {
  const EstadoCalificacionCliente({
    required this.puedeCalificar,
    required this.plazoDias,
    required this.etiquetas,
    this.venceEn,
    this.nombreCliente,
    this.calificacion,
  });

  final bool puedeCalificar;

  /// Cuándo vence el plazo; nulo si el trabajo todavía no terminó.
  final DateTime? venceEn;
  final int plazoDias;

  /// Catálogo cerrado de etiquetas que el servidor deja usar.
  final List<String> etiquetas;
  final String? nombreCliente;

  /// La calificación que ya diste, si existe.
  final CalificacionDada? calificacion;

  bool get yaCalificada => calificacion != null;
}

/// Calificar al cliente de un trabajo, en línea (ADR 0016 y 0025): sin red
/// lanza `SinConexion` y no se encola nada.
abstract interface class CalificarClienteRepositorio {
  /// `GET /api/solicitudes/{id}/calificar-cliente`.
  Future<EstadoCalificacionCliente> estado(int solicitudId);

  /// `POST /api/solicitudes/{id}/calificar-cliente`. Se guarda una sola vez
  /// por trabajo: un `409` llega como `OperacionRechazada` con `codigo: 409`
  /// (ya calificaste) y un `422`, con el motivo del servidor (plazo vencido,
  /// etiqueta que no corresponde).
  Future<CalificacionDada> calificar(
    int solicitudId, {
    required int estrellas,
    Set<String> etiquetas = const {},
    String? comentario,
  });
}
