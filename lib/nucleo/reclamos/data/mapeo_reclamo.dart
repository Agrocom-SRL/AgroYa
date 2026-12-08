import 'package:decimal/decimal.dart';

import '../domain/reclamo.dart';

/// Traduce el JSON de `Reclamo` del contrato al dominio, a mano (ADR 0001).
/// Importes como decimal exacto: nunca `double`.
abstract final class MapeoReclamo {
  static Reclamo? reclamo(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final solicitud = json['solicitud_id'];
    final creada = _fecha(json['creada_en']);
    final lado = LadoReclamo.desde(json['abierta_por']);
    if (id is! num || solicitud is! num || creada == null || lado == null) {
      return null;
    }
    return Reclamo(
      id: id.toInt(),
      solicitudId: solicitud.toInt(),
      abiertaPor: lado,
      motivo: MotivoReclamo.desde(json['motivo']),
      detalle: '${json['detalle'] ?? ''}',
      montoEnReclamo: _monto(json['monto_en_reclamo']),
      estado: EstadoReclamo.desde(json['estado']),
      ronda: json['ronda'] is num ? (json['ronda'] as num).toInt() : 1,
      creadaEn: creada,
      respondeAntesDe: _fecha(json['responde_antes_de']),
      apelableHasta: _fecha(json['apelable_hasta']),
      mensajes: [
        if (json['mensajes'] is List)
          for (final m in json['mensajes'] as List) ?_mensaje(m),
      ],
      resoluciones: [
        if (json['resoluciones'] is List)
          for (final r in json['resoluciones'] as List) ?_resolucion(r),
      ],
    );
  }

  static MensajeReclamo? _mensaje(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final creado = _fecha(json['creado_en']);
    if (id is! num || creado == null) return null;
    return MensajeReclamo(
      id: id.toInt(),
      autor: AutorReclamo.desde(json['autor_rol']),
      tipo: TipoMensajeReclamo.desde(json['tipo']),
      texto: '${json['texto'] ?? ''}',
      creadoEn: creado,
    );
  }

  static ResolucionReclamo? _resolucion(Object? json) {
    if (json is! Map) return null;
    final resuelta = _fecha(json['resuelta_en']);
    if (resuelta == null) return null;
    return ResolucionReclamo(
      ronda: json['ronda'] is num ? (json['ronda'] as num).toInt() : 1,
      resultado: ResultadoReclamo.desde(json['resultado']),
      montoReembolso: _monto(json['monto_reembolso']),
      motivo: '${json['motivo'] ?? ''}',
      derivadaASeguro: json['derivada_a_seguro'] == true,
      resueltaEn: resuelta,
    );
  }

  static Decimal _monto(Object? valor) =>
      Decimal.tryParse('${valor ?? ''}') ?? Decimal.zero;

  static DateTime? _fecha(Object? valor) =>
      valor is String ? DateTime.tryParse(valor)?.toLocal() : null;
}
