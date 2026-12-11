import 'package:uuid/uuid.dart';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/calificar_cliente/data/mapeo_calificacion_cliente.dart';
import 'package:agroya/operador/calificar_cliente/domain/calificacion_cliente.dart';

/// Calificar al cliente contra la API. Sin outbox: es una acción en línea con
/// confirmación del servidor.
class CalificarClienteRed implements CalificarClienteRepositorio {
  CalificarClienteRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<EstadoCalificacionCliente> estado(int solicitudId) async =>
      MapeoCalificacionCliente.estado(
        await _http.obtener('/api/solicitudes/$solicitudId/calificar-cliente'),
      );

  @override
  Future<CalificacionDada> calificar(
    int solicitudId, {
    required int estrellas,
    Set<String> etiquetas = const {},
    String? comentario,
  }) async {
    final texto = comentario?.trim();
    final r = await _http.enviar(
      '/api/solicitudes/$solicitudId/calificar-cliente',
      datos: {
        // Derivado del trabajo: un reintento es el mismo registro y el
        // servidor responde `200` sin duplicarlo.
        'uuid_cliente': const Uuid().v5(
          Namespace.url.value,
          'calificacion-cliente-$solicitudId',
        ),
        'estrellas': estrellas,
        'etiquetas': etiquetas.toList(),
        if (texto != null && texto.isNotEmpty) 'comentario': texto,
      },
    );
    final dada = MapeoCalificacionCliente.calificacion(r['calificacion']);
    if (dada == null) {
      throw const OperacionRechazada(
        'No pudimos leer la calificación. Vuelve a intentarlo en un momento.',
      );
    }
    return dada;
  }
}
