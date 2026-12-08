import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';

/// Rescindir el contrato contra la API. Sin outbox:
/// es una acción en línea con confirmación del servidor.
class AccionesContratoRed implements AccionesContratoRepositorio {
  AccionesContratoRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<void> rescindir(int solicitudId, {required String motivo}) async {
    await _http.enviar(
      '/api/solicitudes/$solicitudId/rescindir',
      datos: {'motivo': motivo.trim()},
    );
  }
}
