import 'api_base_url.dart';

/// Configuración del canal en vivo (Reverb, protocolo Pusher). Entra por
/// `--dart-define` (ADR 0004). Sin clave o sin host el canal queda apagado y
/// la app sigue con su consulta periódica.
class ConfigReverb {
  const ConfigReverb({
    required this.clave,
    required this.host,
    required this.puerto,
    required this.esquema,
    required this.origen,
  });

  /// Lee los `--dart-define` y deriva el `Origin` de [apiBaseUrl].
  factory ConfigReverb.delEntorno() => ConfigReverb(
    clave: const String.fromEnvironment('REVERB_APP_KEY'),
    host: const String.fromEnvironment('REVERB_HOST'),
    puerto: const int.fromEnvironment('REVERB_PORT', defaultValue: 443),
    esquema: const String.fromEnvironment('REVERB_SCHEME', defaultValue: 'wss'),
    origen: origenDe(apiBaseUrl),
  );

  /// `REVERB_APP_KEY`.
  final String clave;
  final String host;
  final int puerto;

  /// `wss` (o `ws` solo en el entorno local).
  final String esquema;

  /// Valor de la cabecera `Origin`: el dominio de la API. Reverb rechaza al
  /// cliente nativo que no lo manda.
  final String origen;

  static bool _esLocal(String host) =>
      host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';

  /// Encendido solo con clave, host y un esquema permitido: `wss`, o `ws`
  /// en local.
  bool get habilitado =>
      clave.isNotEmpty &&
      host.isNotEmpty &&
      (esquema == 'wss' || (esquema == 'ws' && _esLocal(host)));

  /// La URL del socket. La clave de la aplicación es pública; el token de la
  /// persona nunca va acá.
  Uri get uri => Uri(
    scheme: esquema,
    host: host,
    port: puerto,
    path: '/app/$clave',
    queryParameters: const {
      'protocol': '7',
      'client': 'agroya',
      'version': '1',
    },
  );

  static String origenDe(String url) {
    final u = Uri.parse(url);
    final puertoExplicito = u.hasPort && u.port != 0 ? ':${u.port}' : '';
    return '${u.scheme}://${u.host}$puertoExplicito';
  }
}
