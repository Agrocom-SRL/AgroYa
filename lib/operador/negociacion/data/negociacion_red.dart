import 'dart:typed_data';

import 'package:agroya/nucleo/paginacion/cursor_api.dart';
import 'package:agroya/nucleo/paginacion/pagina_de.dart';
import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/moderacion/domain/moderacion.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';
import 'package:agroya/nucleo/marketplace/precio/justificacion_precio.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show OperacionRechazada;
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/data/mapeo_negociacion.dart';

/// Mapa de solicitudes abiertas y primera oferta, contra la API
/// (`/api/solicitudes-abiertas`, `/api/solicitudes/{id}/ofertas`). Sin
/// outbox: ofertar es una acción de dos partes que el servidor resuelve de
/// forma atómica (ADR 0016).
class MercadoRed implements MercadoRepositorio {
  MercadoRed(this._http, [UbicacionesRed? ubicaciones])
    : _ubicaciones = ubicaciones ?? UbicacionesRed(_http);

  final MarketplaceHttp _http;

  /// Nombres de departamentos y provincias para mostrar la ubicación.
  final UbicacionesRed _ubicaciones;

  @override
  Future<PaginaSolicitudesAbiertas> solicitudes(
    FiltrosMapa filtros, {
    String? cursor,
  }) async {
    final ubicaciones = await _ubicaciones.cargar();
    final cuerpo = await _http.obtener(
      '/api/solicitudes-abiertas',
      query: MapeoNegociacion.consulta(filtros, cursor: cursor),
    );
    return PaginaSolicitudesAbiertas(
      solicitudes: [
        for (final s in (cuerpo['solicitudes'] as List? ?? const []))
          MapeoNegociacion.solicitud(
            Map<String, dynamic>.from(s as Map),
            ubicaciones,
          ),
      ],
      siguienteCursor: cuerpo['siguiente_cursor'] as String?,
    );
  }

  @override
  Future<SolicitudAbierta> detalle(int solicitudId) async {
    final ubicaciones = await _ubicaciones.cargar();
    final cuerpo = await _http.obtener(
      '/api/solicitudes-abiertas/$solicitudId',
    );
    return MapeoNegociacion.solicitud(
      Map<String, dynamic>.from(cuerpo['solicitud'] as Map),
      ubicaciones,
    );
  }

  @override
  Future<OfertaNegociada> ofertar({
    required int solicitudId,
    required String uuidCliente,
    required TipoOferta tipo,
    Decimal? precioHa,
    String? nota,
    String? justificacionPrecio,
    String? dronId,
  }) async {
    final cuerpo = await _http.enviar(
      '/api/solicitudes/$solicitudId/ofertas',
      datos: {
        'uuid_cliente': uuidCliente,
        'tipo': tipo == TipoOferta.aceptaPropuesta
            ? 'acepta_propuesta'
            : 'contraoferta',
        if (tipo == TipoOferta.contraoferta && precioHa != null)
          'precio_ha': precioHa.toString(),
        if (nota != null && nota.trim().isNotEmpty) 'nota': nota.trim(),
        'dron_id': ?int.tryParse(dronId ?? ''),
        // El total (`monto_estimado`) nunca se envía: lo calcula el servidor.
        'justificacion_precio': ?JustificacionPrecio.normalizar(
          justificacionPrecio,
        ),
      },
    );
    return MapeoNegociacion.oferta(
      Map<String, dynamic>.from(cuerpo['oferta'] as Map),
    );
  }
}

/// `trabajo_en_marcha` de `GET /api/proveedores/mi`.
class TrabajoEnMarchaRed implements TrabajoEnMarchaRepositorio {
  TrabajoEnMarchaRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<TrabajoEnMarcha?> leer() async {
    final cuerpo = await _http.obtener('/api/proveedores/mi');
    return MapeoNegociacion.trabajoEnMarcha(cuerpo['trabajo_en_marcha']);
  }
}

/// Mis ofertas y su negociación (`/api/ofertas`).
class NegociacionRed implements NegociacionRepositorio {
  NegociacionRed(this._http, [UbicacionesRed? ubicaciones])
    : _ubicaciones = ubicaciones ?? UbicacionesRed(_http);

  final MarketplaceHttp _http;

  /// Nombres de departamentos para mostrar dónde queda cada solicitud.
  final UbicacionesRed _ubicaciones;

  @override
  Future<PaginaDe<OfertaNegociada>> misOfertasPagina({Object? desde}) async {
    final ubicaciones = await _ubicaciones.cargar();
    final cuerpo = await _http.obtener(
      '/api/ofertas',
      query: CursorApi.query(desde),
    );
    return CursorApi.pagina(cuerpo, [
      for (final o in (cuerpo['ofertas'] as List? ?? const []))
        MapeoNegociacion.oferta(
          Map<String, dynamic>.from(o as Map),
          ubicaciones,
        ),
    ]);
  }

  @override
  Future<List<OfertaNegociada>> misOfertas() async {
    final todas = <OfertaNegociada>[];
    Object? desde;
    // El tope evita un bucle si el servidor repite el cursor.
    for (var i = 0; i < 50; i++) {
      final p = await misOfertasPagina(desde: desde);
      todas.addAll(p.items);
      if (!p.hayMas || p.siguiente == desde) break;
      desde = p.siguiente;
    }
    return todas;
  }

  Future<OfertaNegociada> _accion(String ruta, [Object? datos]) async {
    final cuerpo = await _http.enviar(ruta, datos: datos);
    return MapeoNegociacion.oferta(
      Map<String, dynamic>.from(cuerpo['oferta'] as Map),
      await _ubicaciones.cargar(),
    );
  }

  @override
  Future<OfertaNegociada> contraofertar(
    int ofertaId, {
    required Decimal precioHa,
    required String uuidCliente,
    String? nota,
    String? justificacionPrecio,
  }) => _accion('/api/ofertas/$ofertaId/contraofertar', {
    'precio_ha': precioHa.toString(),
    'uuid_cliente': uuidCliente,
    if (nota != null && nota.trim().isNotEmpty) 'nota': nota.trim(),
    'justificacion_precio': ?JustificacionPrecio.normalizar(
      justificacionPrecio,
    ),
  });

  @override
  Future<OfertaNegociada> aceptar(int ofertaId) =>
      _accion('/api/ofertas/$ofertaId/aceptar');

  @override
  Future<OfertaNegociada> rechazar(int ofertaId) =>
      _accion('/api/ofertas/$ofertaId/rechazar');

  @override
  Future<OfertaNegociada> retirar(int ofertaId) =>
      _accion('/api/ofertas/$ofertaId/retirar');
}

/// Chat con el cliente (`/api/solicitudes/{id}/mensajes`): el repositorio
/// común del chat (ADR 0060, fase 7) sobre la puerta HTTP del operador.
class MensajesRed implements ChatRepositorio {
  MensajesRed(this._http);

  final MarketplaceHttp _http;

  @override
  MensajeChat? mensajeDeEvento(Map<String, dynamic> json) {
    try {
      return MapeoNegociacion.mensaje(json);
    } on Object {
      return null;
    }
  }

  @override
  Future<PaginaMensajes> mensajes(
    String solicitudId, {
    String? despues,
    String? antes,
  }) async {
    final cuerpo = await _http.obtener(
      '/api/solicitudes/$solicitudId/mensajes',
      query: {'despues': ?despues, 'antes': ?antes, 'limite': 50},
    );
    final cursor = cuerpo['cursor'];
    final cursorAntes = cuerpo['cursor_antes'];
    return PaginaMensajes(
      mensajes: [
        for (final m in (cuerpo['mensajes'] as List? ?? const []))
          MapeoNegociacion.mensaje(Map<String, dynamic>.from(m as Map)),
      ],
      cursor: cursor == null ? despues : '$cursor',
      cursorAntes: cursorAntes == null ? null : '$cursorAntes',
      soloLectura: cuerpo['solo_lectura'] == true,
      moderacion: EstadoModeracionChat.deJson(cuerpo),
    );
  }

  @override
  Future<MensajeChat> enviarMensaje(
    String solicitudId, {
    required String texto,
    required String claveCliente,
  }) => _cerrado(() async {
    final cuerpo = await _http.enviar(
      '/api/solicitudes/$solicitudId/mensajes',
      datos: {'uuid_cliente': claveCliente, 'texto': texto.trim()},
    );
    return MapeoNegociacion.mensaje(
      Map<String, dynamic>.from(cuerpo['mensaje'] as Map),
    );
  });

  /// Envía una foto ya comprimida a menos de 300 KB, con pie opcional. Con
  /// el chat cerrado lanza `ChatCerrado`; una foto rechazada (422
  /// `evidencia_muy_grande`), `OperacionRechazada`.
  @override
  Future<MensajeChat> enviarFoto(
    String solicitudId, {
    required Uint8List bytes,
    required String claveCliente,
    String? pie,
  }) => _cerrado(() async {
    final cuerpo = await _http.subir(
      '/api/solicitudes/$solicitudId/mensajes/fotos',
      campos: {
        'uuid_cliente': claveCliente,
        if (pie != null && pie.trim().isNotEmpty) 'texto': pie.trim(),
      },
      campoArchivo: 'archivo',
      bytes: bytes,
    );
    return MapeoNegociacion.mensaje(
      Map<String, dynamic>.from(cuerpo['mensaje'] as Map),
    );
  });

  /// El 409 `chat_cerrado` llega como `OperacionRechazada`: el chat común lo
  /// espera como `ChatCerrado`.
  Future<T> _cerrado<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on OperacionRechazada catch (e) {
      if (e.motivo == 'chat_cerrado') throw const ChatCerrado();
      rethrow;
    }
  }

  @override
  Future<Uint8List> archivo(String ruta) async =>
      Uint8List.fromList(await _http.descargar(ruta));

  @override
  Future<void> marcarLeidos(String solicitudId, String cursor) async {
    await _http.enviar(
      '/api/solicitudes/$solicitudId/mensajes/leidos',
      datos: {'hasta': int.tryParse(cursor) ?? 0},
    );
  }
}

/// Preferencias de aviso (`/api/notificaciones/preferencias`).
class AvisosRed implements AvisosRepositorio {
  AvisosRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<PreferenciasAviso> leer() async {
    final cuerpo = await _http.obtener('/api/notificaciones/preferencias');
    return MapeoNegociacion.preferencias(
      Map<String, dynamic>.from(cuerpo['preferencias'] as Map),
    );
  }

  @override
  Future<PreferenciasAviso> guardar(PreferenciasAviso preferencias) async {
    final cuerpo = await _http.guardar(
      '/api/notificaciones/preferencias',
      datos: MapeoNegociacion.preferenciasAJson(preferencias),
    );
    return MapeoNegociacion.preferencias(
      Map<String, dynamic>.from(cuerpo['preferencias'] as Map),
    );
  }
}
