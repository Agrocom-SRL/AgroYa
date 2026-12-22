import 'dart:typed_data';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/moderacion/domain/moderacion.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import '../../red/mapeo_solicitud.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';

/// Chat contra la API (`/api/solicitudes/{id}/mensajes`, paginado por
/// cursor).
class ChatRed implements ChatRepositorio {
  ChatRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<PaginaMensajes> mensajes(
    String solicitudId, {
    String? despues,
    String? antes,
  }) async {
    final r = await _http.obtener(
      '/api/solicitudes/$solicitudId/mensajes',
      query: {'despues': ?despues, 'antes': ?antes, 'limite': 50},
    );
    final lista = r['mensajes'];
    return PaginaMensajes(
      mensajes: [
        if (lista is List)
          for (final m in lista)
            if (m is Map) ?_mensaje(Map<String, dynamic>.from(m)),
      ],
      cursor: r['cursor'] == null ? despues : '${r['cursor']}',
      soloLectura: r['solo_lectura'] == true,
      cursorAntes: r['cursor_antes'] == null ? null : '${r['cursor_antes']}',
      moderacion: EstadoModeracionChat.deJson(r),
    );
  }

  @override
  MensajeChat? mensajeDeEvento(Map<String, dynamic> json) => _mensaje(json);

  MensajeChat? _mensaje(Map<String, dynamic> m) {
    final creado = MapeoSolicitud.fecha(m['creado_en']);
    if (creado == null) return null;
    return MensajeChat(
      id: '${m['id']}',
      texto: '${m['texto']}',
      creadoEn: creado,
      propio: m['propio'] == true,
      claveCliente: m['uuid_cliente'] as String?,
      tipo: switch (m['tipo']) {
        'foto' => TipoMensajeChat.foto,
        'sistema' => TipoMensajeChat.sistema,
        _ => TipoMensajeChat.texto,
      },
      evento: m['evento'] as String?,
      ruta: m['url'] as String?,
      oculto: m['oculto'] == true,
      puedeReportar: m['puede_reportar'] == true,
      reportadoPorMi: m['reportado_por_mi'] == true,
    );
  }

  @override
  Future<MensajeChat> enviarFoto(
    String solicitudId, {
    required Uint8List bytes,
    required String claveCliente,
    String? pie,
  }) async {
    final r = await _http.subir(
      '/api/solicitudes/$solicitudId/mensajes/fotos',
      campos: {
        'uuid_cliente': claveCliente,
        if (pie != null && pie.trim().isNotEmpty) 'texto': pie.trim(),
      },
      campoArchivo: 'archivo',
      bytes: bytes,
    );
    final m = r['mensaje'];
    final mensaje = m is Map ? _mensaje(Map<String, dynamic>.from(m)) : null;
    if (mensaje == null) {
      throw const OperacionRechazada('No pudimos enviar la foto.');
    }
    return mensaje;
  }

  @override
  Future<MensajeChat> enviarMensaje(
    String solicitudId, {
    required String texto,
    required String claveCliente,
  }) async {
    final r = await _http.enviar(
      '/api/solicitudes/$solicitudId/mensajes',
      datos: {'uuid_cliente': claveCliente, 'texto': texto.trim()},
    );
    final m = r['mensaje'];
    final mensaje = m is Map ? _mensaje(Map<String, dynamic>.from(m)) : null;
    if (mensaje == null) {
      throw const OperacionRechazada('No pudimos enviar el mensaje.');
    }
    return mensaje;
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
