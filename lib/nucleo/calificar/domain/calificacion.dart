/// La calificación que una parte escribió sobre la otra en un trabajo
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

/// Lo que el servidor dice de la calificación de un trabajo
/// (`CalificacionesDelServicio`): si se puede calificar, hasta cuándo, qué
/// etiquetas ofrece y la calificación ya dada. La app no calcula el plazo ni
/// el catálogo: muestra lo que llega. Es el mismo modelo para el cliente (que
/// califica al proveedor) y para el proveedor (que califica al cliente).
class EstadoCalificacion {
  const EstadoCalificacion({
    required this.puedeCalificar,
    required this.plazoDias,
    required this.etiquetas,
    this.venceEn,
    this.nombre,
    this.calificacion,
  });

  final bool puedeCalificar;

  /// Cuándo vence el plazo; nulo si el trabajo todavía no terminó.
  final DateTime? venceEn;
  final int plazoDias;

  /// Catálogo cerrado de etiquetas que el servidor deja usar.
  final List<String> etiquetas;

  /// A quién se califica (el proveedor o el cliente del trabajo).
  final String? nombre;

  /// La calificación que ya diste, si existe.
  final CalificacionDada? calificacion;

  bool get yaCalificada => calificacion != null;
}

/// Un trabajo concreto que se califica, en línea: sin red lanza
/// `SinConexion` y no se encola nada. Cada app lo implementa con su
/// repositorio; un `409` llega como `OperacionRechazada` con `codigo: 409`
/// (ya calificaste).
abstract interface class FuenteCalificar {
  Future<EstadoCalificacion> estado();

  Future<CalificacionDada> calificar({
    required int estrellas,
    Set<String> etiquetas = const {},
    String? comentario,
  });
}
