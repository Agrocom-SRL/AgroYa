import '../../api/api_client.dart';
import '../../api/api_excepcion.dart';
import 'canal_en_vivo_pusher.dart';

/// Firma de canales privados y consulta del id de la cuenta, por la API con
/// el token del dispositivo (Bearer, que pone `ApiClient`).
class AutorizadorBroadcasting {
  const AutorizadorBroadcasting(this._api);

  final ApiClient _api;

  Future<String> autorizar(String socketId, String canal) async {
    try {
      final r = await _api.post(
        '/api/broadcasting/auth',
        data: {'socket_id': socketId, 'channel_name': canal},
      );
      final cuerpo = r.data;
      final auth = cuerpo is Map ? cuerpo['auth'] : null;
      if (auth is! String) throw const AutorizacionDenegada();
      return auth;
    } on ApiExcepcionServidor catch (e) {
      if (e.codigo == 401 || e.codigo == 403) {
        throw const AutorizacionDenegada();
      }
      rethrow;
    }
  }

  /// `usuario.id` de `GET /api/auth/sesion`.
  Future<int?> idDeUsuario() async {
    final r = await _api.get('/api/auth/sesion');
    final cuerpo = r.data;
    final usuario = cuerpo is Map ? cuerpo['usuario'] : null;
    final id = usuario is Map ? usuario['id'] : null;
    return id is int ? id : null;
  }
}
