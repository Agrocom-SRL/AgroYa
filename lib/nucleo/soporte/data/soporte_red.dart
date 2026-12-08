import 'dart:typed_data';

import '../../api/marketplace_http.dart';
import '../../marketplace/dominio/falla.dart';
import '../domain/soporte.dart';

/// Traduce el JSON de los tickets de soporte (esquemas `TicketDeSoporte` y
/// `CapturaDeTicket` del contrato) al dominio.
abstract final class MapeoSoporte {
  static TicketSoporte? ticket(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final creado = _fecha(json['creado_en']);
    if (id is! num || creado == null) return null;
    return TicketSoporte(
      id: id.toInt(),
      categoria: CategoriaTicket.desde(json['categoria']),
      asunto: '${json['asunto'] ?? ''}',
      detalle: '${json['detalle'] ?? ''}',
      estado: EstadoTicket.desde(json['estado']),
      creadoEn: creado,
      actualizadoEn: _fecha(json['actualizado_en']) ?? creado,
      app: json['app'] is String ? json['app'] as String : null,
      versionApp: json['version_app'] is String
          ? json['version_app'] as String
          : null,
      solicitudId: json['solicitud_id'] is num
          ? (json['solicitud_id'] as num).toInt()
          : null,
      cerradoEn: _fecha(json['cerrado_en']),
      cerradoPor: json['cerrado_por'] is String
          ? json['cerrado_por'] as String
          : null,
      reabribleHasta: _fecha(json['reabrible_hasta']),
      capturas: _capturas(json['capturas']),
      mensajes: [
        if (json['mensajes'] is List)
          for (final m in json['mensajes'] as List) ?_mensaje(m),
      ],
    );
  }

  static MensajeTicket? _mensaje(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final creado = _fecha(json['creado_en']);
    if (id is! num || creado == null) return null;
    return MensajeTicket(
      id: id.toInt(),
      autor: AutorTicket.desde(json['autor']),
      texto: '${json['texto'] ?? ''}',
      creadoEn: creado,
      capturas: _capturas(json['capturas']),
    );
  }

  static List<CapturaTicket> _capturas(Object? json) => [
    if (json is List)
      for (final c in json)
        if (c is Map && c['id'] is num)
          CapturaTicket(
            id: (c['id'] as num).toInt(),
            mime: '${c['mime'] ?? 'image/jpeg'}',
            peso: c['peso'] is num ? (c['peso'] as num).toInt() : 0,
            urlMiniatura: '${c['url_miniatura'] ?? c['url'] ?? ''}',
            urlMedia: '${c['url_media'] ?? c['url'] ?? ''}',
          ),
  ];

  static DateTime? _fecha(Object? valor) =>
      valor is String ? DateTime.tryParse(valor)?.toLocal() : null;

  /// El `soporte_ticket` de `GET /api/medios/limites`; si falta, los de
  /// reserva.
  static LimitesCapturas limites(Map<String, dynamic> json) {
    final porEntidad = json['por_entidad'];
    final maximo = porEntidad is Map && porEntidad['soporte_ticket'] is num
        ? (porEntidad['soporte_ticket'] as num).toInt()
        : null;
    final peso = json['peso_maximo_kb'];
    const reserva = LimitesCapturas();
    return LimitesCapturas(
      maximo: maximo ?? reserva.maximo,
      pesoMaximoKb: peso is num ? peso.toInt() : reserva.pesoMaximoKb,
    );
  }
}

/// Soporte contra la API (`/api/soporte/tickets`). Online-first: sin red
/// lanza [SinConexion] y no deja nada pendiente.
class SoporteRed implements SoporteRepositorio {
  SoporteRed(this._http);

  final MarketplaceHttp _http;

  static const _base = '/api/soporte/tickets';

  TicketSoporte _de(Map<String, dynamic> r) {
    final t = MapeoSoporte.ticket(r['ticket']);
    if (t == null) {
      throw const OperacionRechazada(
        'No pudimos leer la respuesta de soporte. Vuelve a intentarlo.',
      );
    }
    return t;
  }

  @override
  Future<PaginaTickets> listar({EstadoTicket? estado, int pagina = 1}) async {
    final r = await _http.obtener(
      _base,
      query: {'estado': ?estado?.valor, 'page': pagina},
    );
    final lista = r['tickets'];
    return PaginaTickets(
      tickets: [
        if (lista is List)
          for (final t in lista) ?MapeoSoporte.ticket(t),
      ],
      pagina: r['pagina'] is num ? (r['pagina'] as num).toInt() : pagina,
      paginas: r['paginas'] is num ? (r['paginas'] as num).toInt() : 1,
      total: r['total'] is num ? (r['total'] as num).toInt() : 0,
    );
  }

  @override
  Future<TicketSoporte> ver(int id) async =>
      _de(await _http.obtener('$_base/$id'));

  @override
  Future<TicketSoporte> abrir(NuevoTicket nuevo) async {
    final campos = <String, Object?>{
      'categoria': nuevo.categoria.valor,
      'asunto': nuevo.asunto.trim(),
      'detalle': nuevo.detalle.trim(),
      'app': nuevo.app,
      'version_app': nuevo.versionApp,
      'solicitud_id': nuevo.solicitudId,
    };
    final r = nuevo.capturas.isEmpty
        ? await _http.enviar(
            _base,
            datos: {
              for (final e in campos.entries)
                if (e.value != null) e.key: e.value,
            },
          )
        : await _http.subirVarios(
            _base,
            campos: campos,
            campoArchivos: 'capturas[]',
            archivos: nuevo.capturas,
          );
    return _de(r);
  }

  @override
  Future<TicketSoporte> responder(
    int id, {
    required String texto,
    List<Uint8List> capturas = const [],
  }) async {
    final r = capturas.isEmpty
        ? await _http.enviar(
            '$_base/$id/mensajes',
            datos: {'texto': texto.trim()},
          )
        : await _http.subirVarios(
            '$_base/$id/mensajes',
            campos: {'texto': texto.trim()},
            campoArchivos: 'capturas[]',
            archivos: capturas,
          );
    return _de(r);
  }

  @override
  Future<TicketSoporte> cerrar(int id) async =>
      _de(await _http.enviar('$_base/$id/cerrar'));

  @override
  Future<TicketSoporte> reabrir(int id) async =>
      _de(await _http.enviar('$_base/$id/reabrir'));

  @override
  Future<LimitesCapturas> limites() async {
    try {
      return MapeoSoporte.limites(await _http.obtener('/api/medios/limites'));
    } on FallaMarketplace {
      // Los de reserva: el servidor vuelve a validar al enviar.
      return const LimitesCapturas();
    }
  }

  @override
  Future<Uint8List> captura(String ruta) async =>
      Uint8List.fromList(await _http.descargar(ruta));
}
