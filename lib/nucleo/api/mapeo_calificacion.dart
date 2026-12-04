import '../marketplace/dominio/dominio.dart';

/// Mapeo de una calificación recibida, el mismo en las dos apps: el operador
/// lee las suyas de `GET /api/calificaciones/recibidas` (esquema
/// `Calificacion`) y el cliente sus reseñas de `GET
/// /api/clientes/mi/calificaciones` (esquema `ResenaDelCliente`, ADR 0051
/// de `agrocom-api`), con los mismos nombres de campo: `solicitud_id`,
/// `estrellas`, `comentario` y `creada_en`. La reseña del cliente trae
/// además `autor.nombre`; si falta, se usa [autorPorDefecto].
abstract final class MapeoCalificacion {
  static CalificacionRecibida recibida(
    Map<dynamic, dynamic> json, {
    required String autorPorDefecto,
  }) {
    final autor = json['autor'];
    final nombre = autor is Map ? '${autor['nombre'] ?? ''}'.trim() : '';
    final comentario = json['comentario'];
    return CalificacionRecibida(
      servicioId: '${json['solicitud_id']}',
      autor: nombre.isEmpty ? autorPorDefecto : nombre,
      puntaje: (json['estrellas'] as num?)?.toInt() ?? 0,
      fecha: DateTime.tryParse('${json['creada_en']}') ?? DateTime.now(),
      comentario: comentario is String && comentario.trim().isNotEmpty
          ? comentario
          : null,
    );
  }

  /// Las calificaciones de una lista JSON; ignora lo que no es un objeto.
  static List<CalificacionRecibida> lista(
    Object? json, {
    required String autorPorDefecto,
  }) => [
    if (json is List)
      for (final c in json)
        if (c is Map) recibida(c, autorPorDefecto: autorPorDefecto),
  ];
}
