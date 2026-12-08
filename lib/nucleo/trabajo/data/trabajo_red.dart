import '../../api/marketplace_http.dart';
import '../../marketplace/dominio/falla.dart';
import '../domain/trabajo.dart';
import 'mapeo_trabajo.dart';

/// «Rescindir trabajo» contra la API (ADR 0058). Sin outbox: cada llamada es
/// en línea y la confirma el servidor.
class TrabajoRed implements TrabajoRepositorio {
  TrabajoRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<ConsecuenciasRescision> consecuencias(int solicitudId) async =>
      MapeoTrabajo.consecuencias(
        await _http.obtener(
          '/api/solicitudes/$solicitudId/rescision/consecuencia',
        ),
      );

  @override
  Future<void> rescindir(
    int solicitudId, {
    required String motivo,
    required CausaRescision causa,
    String? versionConsecuencia,
  }) async {
    try {
      await _http.enviar(
        '/api/solicitudes/$solicitudId/rescindir',
        datos: {
          'motivo': motivo.trim(),
          'causa': causa.codigo,
          'version_consecuencia': ?versionConsecuencia,
        },
      );
    } on OperacionRechazada catch (e) {
      if (e.motivo == 'consecuencia_cambio') {
        final vigente = MapeoTrabajo.consecuenciaDeConflicto(e.detalle);
        if (vigente != null) throw ConsecuenciaCambio(vigente);
      }
      rethrow;
    }
  }
}
