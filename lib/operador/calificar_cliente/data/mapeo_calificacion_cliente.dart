import '../domain/calificacion_cliente.dart';

/// Traduce `CalificacionesDelServicio` y `Calificacion` del contrato al
/// dominio, a mano (ADR 0001).
abstract final class MapeoCalificacionCliente {
  static EstadoCalificacionCliente estado(Map<String, dynamic> json) {
    String? nombre;
    CalificacionDada? dada;
    final sujetos = json['sujetos'];
    if (sujetos is List) {
      for (final s in sujetos) {
        if (s is! Map || s['tipo'] != 'cliente') continue;
        nombre = s['nombre'] is String ? s['nombre'] as String : null;
        dada = calificacion(s['calificacion']);
        break;
      }
    }
    return EstadoCalificacionCliente(
      puedeCalificar: json['puede_calificar'] == true,
      venceEn: _fecha(json['vence_en']),
      plazoDias: json['plazo_dias'] is num
          ? (json['plazo_dias'] as num).toInt()
          : 7,
      etiquetas: [
        if (json['etiquetas'] is List)
          for (final e in json['etiquetas'] as List)
            if (e is String) e,
      ],
      nombreCliente: nombre,
      calificacion: dada,
    );
  }

  static CalificacionDada? calificacion(Object? json) {
    if (json is! Map) return null;
    final estrellas = json['estrellas'];
    if (estrellas is! num) return null;
    final comentario = json['comentario'];
    return CalificacionDada(
      estrellas: estrellas.toInt().clamp(1, 5),
      etiquetas: [
        if (json['etiquetas'] is List)
          for (final e in json['etiquetas'] as List)
            if (e is String) e,
      ],
      comentario: comentario is String && comentario.trim().isNotEmpty
          ? comentario
          : null,
      creadaEn: _fecha(json['creada_en']),
    );
  }

  static DateTime? _fecha(Object? valor) =>
      valor is String ? DateTime.tryParse(valor)?.toLocal() : null;
}
