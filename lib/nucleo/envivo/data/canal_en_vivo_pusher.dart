import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/io.dart';

import '../domain/canal_en_vivo.dart';
import 'trama_pusher.dart';

/// El servidor negó la suscripción (`401` o `403`): no se reintenta.
class AutorizacionDenegada implements Exception {
  const AutorizacionDenegada();
}

/// Pide la firma de un canal privado (`POST /api/broadcasting/auth`).
typedef AutorizadorDeCanal =
    Future<String> Function(String socketId, String canal);

/// Una conexión de texto abierta.
abstract class ConexionSocket {
  Stream<String> get mensajes;
  void enviar(String texto);
  Future<void> cerrar();
}

typedef ConectorDeSocket =
    Future<ConexionSocket> Function(Uri uri, Map<String, String> cabeceras);

/// Conector real: manda la cabecera `Origin` que Reverb exige.
Future<ConexionSocket> conectarPorWebSocket(
  Uri uri,
  Map<String, String> cabeceras,
) async {
  final canal = IOWebSocketChannel.connect(uri, headers: cabeceras);
  await canal.ready;
  return _ConexionWeb(canal);
}

class _ConexionWeb implements ConexionSocket {
  _ConexionWeb(this._canal);
  final IOWebSocketChannel _canal;

  @override
  Stream<String> get mensajes =>
      _canal.stream.where((m) => m is String).cast<String>();
  @override
  void enviar(String texto) => _canal.sink.add(texto);
  @override
  Future<void> cerrar() => _canal.sink.close();
}

/// [CanalEnVivo] sobre el protocolo Pusher de Reverb. El token de la persona
/// solo viaja en la autorización (cabecera Bearer, dentro de
/// [AutorizadorDeCanal]); nunca en la URL ni en logs, y las cargas de los
/// eventos no se escriben en ningún lado.
class CanalEnVivoPusher implements CanalEnVivo {
  CanalEnVivoPusher({
    required this.uri,
    required this.origen,
    required AutorizadorDeCanal autorizar,
    ConectorDeSocket conector = conectarPorWebSocket,
    Duration Function(int intento)? espera,
    this.habilitado = true,
  }) : _autorizar = autorizar,
       _conector = conector,
       _espera = espera ?? esperaCreciente;

  final Uri uri;
  final String origen;
  final AutorizadorDeCanal _autorizar;
  final ConectorDeSocket _conector;
  final Duration Function(int) _espera;

  @override
  final bool habilitado;

  /// 1, 2, 4... hasta un tope de 60 s.
  static Duration esperaCreciente(int intento) =>
      Duration(seconds: (1 << intento.clamp(0, 6)).clamp(1, 60));

  final _estados = StreamController<EstadoCanal>.broadcast();
  final _eventos = StreamController<EventoEnVivo>.broadcast();
  final _deseados = <String>{};
  final _activos = <String>{};
  ConexionSocket? _conexion;
  StreamSubscription<String>? _lectura;
  String? _socketId;
  Timer? _reintento;
  var _estado = EstadoCanal.apagado;
  var _intentos = 0;
  var _quiereEstar = false;
  var _abriendo = false;

  @override
  EstadoCanal get estado => _estado;
  @override
  Stream<EstadoCanal> get estados => _estados.stream;
  @override
  Stream<EventoEnVivo> get eventos => _eventos.stream;

  /// Diagnóstico solo en debug: estado y motivo, nunca tokens, ids de
  /// usuario ni cargas (de los canales solo se dice el tipo).
  static void _registrar(String texto) {
    if (kDebugMode) debugPrint('[envivo] $texto');
  }

  static String _tipoDeCanal(String canal) => canal.split('.').first;

  void _poner(EstadoCanal e) {
    if (_estado == e) return;
    _registrar('estado ${_estado.name} -> ${e.name}');
    _estado = e;
    if (!_estados.isClosed) _estados.add(e);
  }

  @override
  Future<void> conectar() async {
    if (!habilitado) return;
    _quiereEstar = true;
    if (_conexion != null || _abriendo) return;
    _reintento?.cancel();
    _abriendo = true;
    _poner(EstadoCanal.conectando);
    try {
      final c = await _conector(uri, {'Origin': origen});
      if (!_quiereEstar) {
        await c.cerrar();
        return;
      }
      _conexion = c;
      _lectura = c.mensajes.listen(
        _alMensaje,
        onError: (Object _) => _alCaer(),
        onDone: _alCaer,
      );
    } on Object catch (e) {
      _registrar('no se pudo abrir el socket (${e.runtimeType})');
      _alCaer();
    } finally {
      _abriendo = false;
    }
  }

  void _alMensaje(String texto) {
    final t = TramaPusher.leer(texto);
    if (t == null) return;
    switch (t.evento) {
      case 'pusher:connection_established':
        _socketId = t.datos?['socket_id'] as String?;
        _intentos = 0;
        _activos.clear();
        _poner(EstadoCanal.conectado);
        for (final c in _deseados.toList()) {
          unawaited(_suscribirAhora(c));
        }
      case 'pusher:ping':
        _conexion?.enviar(TramaPusher.pong());
      case 'pusher:error':
        // Reverb acepta el handshake y luego avisa con un código (4009 =
        // origen no permitido). Solo se registra el código, no la carga; el
        // cierre del servidor dispara la reconexión.
        _registrar('pusher:error código ${t.datos?['code']}');
      case 'pusher_internal:subscription_succeeded':
        _registrar('suscrito a ${_tipoDeCanal(t.canal ?? '?')}');
      case 'pusher:subscription_error':
        _registrar('suscripción rechazada en ${_tipoDeCanal(t.canal ?? '?')}');
      default:
        if (t.evento.startsWith('pusher')) return;
        final canal = t.canal;
        if (canal == null || t.datos == null) return;
        if (!_eventos.isClosed) {
          _eventos.add(
            EventoEnVivo(canal: canal, evento: t.evento, datos: t.datos!),
          );
        }
    }
  }

  Future<void> _suscribirAhora(String canal) async {
    final socketId = _socketId;
    if (socketId == null || _conexion == null || _activos.contains(canal)) {
      return;
    }
    try {
      final auth = await _autorizar(socketId, canal);
      if (_conexion == null || _socketId != socketId) return;
      _activos.add(canal);
      _conexion!.enviar(TramaPusher.suscribir(canal, auth));
    } on AutorizacionDenegada {
      // 401/403: no se reintenta en bucle; el canal se descarta.
      _registrar('autorización denegada para ${_tipoDeCanal(canal)}');
      _deseados.remove(canal);
    } on Object catch (e) {
      // Fallo de red al firmar: se reintenta al reconectar.
      _registrar('fallo al firmar ${_tipoDeCanal(canal)} (${e.runtimeType})');
    }
  }

  void _alCaer() {
    unawaited(_lectura?.cancel());
    _lectura = null;
    _conexion = null;
    _socketId = null;
    _activos.clear();
    if (!_quiereEstar) return;
    _poner(EstadoCanal.caido);
    _reintento?.cancel();
    final espera = _espera(_intentos++);
    _reintento = Timer(espera, () => unawaited(conectar()));
  }

  @override
  Future<void> suscribir(String canal) async {
    _deseados.add(canal);
    if (_estado == EstadoCanal.conectado) await _suscribirAhora(canal);
  }

  @override
  Future<void> desuscribir(String canal) async {
    _deseados.remove(canal);
    if (_activos.remove(canal)) {
      _conexion?.enviar(TramaPusher.desuscribir(canal));
    }
  }

  @override
  Future<void> cerrar() async {
    _quiereEstar = false;
    _reintento?.cancel();
    _deseados.clear();
    _activos.clear();
    final c = _conexion;
    _conexion = null;
    await _lectura?.cancel();
    _lectura = null;
    _socketId = null;
    _intentos = 0;
    try {
      await c?.cerrar();
    } on Object {
      // Ya estaba cerrada.
    }
    _poner(EstadoCanal.apagado);
  }
}
