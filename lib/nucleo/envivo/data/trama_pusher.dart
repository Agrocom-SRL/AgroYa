import 'dart:convert';

/// Una trama del protocolo Pusher 7 que habla Reverb.
class TramaPusher {
  const TramaPusher({required this.evento, this.canal, this.datos});

  final String evento;
  final String? canal;

  /// `data` ya decodificado: Pusher lo manda como cadena JSON.
  final Map<String, dynamic>? datos;

  /// `null` si la trama no se entiende (se ignora).
  static TramaPusher? leer(String texto) {
    try {
      final j = jsonDecode(texto);
      if (j is! Map<String, dynamic>) return null;
      final evento = j['event'];
      if (evento is! String) return null;
      final d = j['data'];
      Map<String, dynamic>? datos;
      if (d is String && d.isNotEmpty) {
        final x = jsonDecode(d);
        if (x is Map<String, dynamic>) datos = x;
      } else if (d is Map<String, dynamic>) {
        datos = d;
      }
      return TramaPusher(
        evento: evento,
        canal: j['channel'] as String?,
        datos: datos,
      );
    } on FormatException {
      return null;
    }
  }

  static String suscribir(String canal, String auth) => jsonEncode({
    'event': 'pusher:subscribe',
    'data': {'channel': canal, 'auth': auth},
  });

  static String desuscribir(String canal) => jsonEncode({
    'event': 'pusher:unsubscribe',
    'data': {'channel': canal},
  });

  static String pong() => jsonEncode({'event': 'pusher:pong', 'data': {}});
}
