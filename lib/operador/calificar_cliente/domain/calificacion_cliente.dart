import 'package:agroya/nucleo/calificar/domain/calificacion.dart';

export 'package:agroya/nucleo/calificar/domain/calificacion.dart'
    show CalificacionDada;

/// Lo que el servidor dice de la calificación al cliente de un trabajo
/// (`GET /api/solicitudes/{id}/calificar-cliente`): el modelo compartido con
/// la app del cliente.
typedef EstadoCalificacionCliente = EstadoCalificacion;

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
