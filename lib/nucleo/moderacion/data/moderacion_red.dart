import '../../api/marketplace_http.dart';
import '../../marketplace/dominio/falla.dart';
import '../domain/moderacion.dart';

/// Reportar y bloquear contra la API (`/api/mensajes/{id}/reportar`,
/// `/api/solicitudes/{id}/chat/reportar`, `/api/solicitudes/{id}/bloquear` y
/// `/api/bloqueos`). Sin outbox: todo es en línea.
class ModeracionRed implements ModeracionRepositorio {
  ModeracionRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<void> reportarMensaje(
    int mensajeId, {
    required MotivoReporte motivo,
    String? detalle,
    required bool consentimiento,
  }) async {
    await _http.enviar(
      '/api/mensajes/$mensajeId/reportar',
      datos: _cuerpo(motivo, detalle, consentimiento),
    );
  }

  @override
  Future<void> reportarConversacion(
    int solicitudId, {
    required MotivoReporte motivo,
    String? detalle,
    required bool consentimiento,
  }) async {
    await _http.enviar(
      '/api/solicitudes/$solicitudId/chat/reportar',
      datos: _cuerpo(motivo, detalle, consentimiento),
    );
  }

  @override
  Future<Bloqueo> bloquear(int solicitudId) async =>
      _bloqueo(await _http.enviar('/api/solicitudes/$solicitudId/bloquear'));

  @override
  Future<List<Bloqueo>> bloqueos() async {
    final r = await _http.obtener('/api/bloqueos');
    final lista = r['bloqueos'];
    return [
      if (lista is List)
        for (final b in lista)
          if (b is Map) ?mapearBloqueo(Map<String, dynamic>.from(b)),
    ];
  }

  @override
  Future<Bloqueo> desbloquear(int bloqueoId) async =>
      _bloqueo(await _http.enviar('/api/bloqueos/$bloqueoId/desbloquear'));

  Map<String, Object?> _cuerpo(
    MotivoReporte motivo,
    String? detalle,
    bool consentimiento,
  ) {
    final limpio = detalle?.trim();
    return {
      'motivo': motivo.valor,
      if (limpio != null && limpio.isNotEmpty) 'detalle': limpio,
      'consentimiento': consentimiento,
    };
  }

  Bloqueo _bloqueo(Map<String, dynamic> json) {
    final b = json['bloqueo'];
    final bloqueo = b is Map
        ? mapearBloqueo(Map<String, dynamic>.from(b))
        : null;
    if (bloqueo == null) {
      throw const OperacionRechazada(
        'No pudimos leer la respuesta. Vuelve a intentarlo en un momento.',
      );
    }
    return bloqueo;
  }
}

/// Un `BloqueoDeChat` del contrato; `null` si le falta lo indispensable.
Bloqueo? mapearBloqueo(Map<String, dynamic> j) {
  final id = j['id'];
  final solicitud = j['solicitud_id'];
  final cuando = DateTime.tryParse('${j['bloqueado_en']}');
  if (id is! num || solicitud is! num || cuando == null) return null;
  return Bloqueo(
    id: id.toInt(),
    solicitudId: solicitud.toInt(),
    contraparte: '${j['contraparte'] ?? ''}',
    bloqueadoEn: cuando,
    desbloqueadoEn: j['desbloqueado_en'] == null
        ? null
        : DateTime.tryParse('${j['desbloqueado_en']}'),
  );
}
