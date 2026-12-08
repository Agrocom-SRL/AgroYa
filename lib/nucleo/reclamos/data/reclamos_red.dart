import '../../api/marketplace_http.dart';
import '../../marketplace/dominio/falla.dart';
import '../domain/reclamo.dart';
import 'mapeo_reclamo.dart';

/// Los reclamos de un trabajo contra la API (`/api/solicitudes/{id}/reclamo`
/// y `/api/reclamos/{id}/...`). Sin outbox: todo es en línea.
class ReclamosRed implements ReclamosRepositorio {
  ReclamosRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<Reclamo?> delTrabajo(int solicitudId) async {
    try {
      final r = await _http.obtener('/api/solicitudes/$solicitudId/reclamo');
      return _reclamo(r);
    } on OperacionRechazada catch (e) {
      // `404`: el trabajo todavía no tiene reclamo.
      if (e.codigo == 404) return null;
      rethrow;
    }
  }

  @override
  Future<Reclamo> abrir(
    int solicitudId, {
    required MotivoReclamo motivo,
    required String detalle,
  }) async => _reclamo(
    await _http.enviar(
      '/api/solicitudes/$solicitudId/reclamos',
      datos: {'motivo': motivo.valor, 'detalle': detalle.trim()},
    ),
  );

  @override
  Future<Reclamo> escribir(int reclamoId, String texto) async => _reclamo(
    await _http.enviar(
      '/api/reclamos/$reclamoId/mensajes',
      datos: {'texto': texto.trim()},
    ),
  );

  @override
  Future<Reclamo> retirar(int reclamoId) async =>
      _reclamo(await _http.enviar('/api/reclamos/$reclamoId/retirar'));

  Reclamo _reclamo(Map<String, dynamic> json) {
    final r = MapeoReclamo.reclamo(json['reclamo']);
    if (r == null) {
      throw const OperacionRechazada(
        'No pudimos leer el reclamo. Vuelve a intentarlo en un momento.',
      );
    }
    return r;
  }
}
