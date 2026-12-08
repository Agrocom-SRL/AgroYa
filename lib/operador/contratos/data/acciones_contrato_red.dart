import 'package:uuid/uuid.dart';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';

/// Rescindir el contrato y calificar al cliente contra la API. Sin outbox:
/// son acciones en línea con confirmación del servidor.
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

  @override
  Future<void> calificarCliente(
    int solicitudId, {
    required int estrellas,
    Set<EtiquetaCliente> etiquetas = const {},
    String? comentario,
  }) async {
    final texto = comentario?.trim();
    await _http.enviar(
      '/api/solicitudes/$solicitudId/calificar-cliente',
      datos: {
        // Derivado del servicio: un reintento es el mismo registro y el
        // servidor responde `200` sin duplicarlo.
        'uuid_cliente': const Uuid().v5(
          Namespace.url.value,
          'calificacion-cliente-$solicitudId',
        ),
        'estrellas': estrellas,
        'etiquetas': [for (final e in etiquetas) e.codigo],
        if (texto != null && texto.isNotEmpty) 'comentario': texto,
      },
    );
  }
}
