import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/calificar_cliente/domain/calificacion_cliente.dart';

/// Calificar al cliente en memoria para el modo demo (ADR 0010). Responde
/// como el servidor: una segunda calificación del mismo trabajo da `409` y
/// el plazo viene del «servidor».
class CalificarClienteDemo implements CalificarClienteRepositorio {
  CalificarClienteDemo({
    this.latencia = const Duration(milliseconds: 400),
    DateTime Function()? reloj,
  }) : _reloj = reloj ?? DateTime.now;

  final Duration latencia;
  final DateTime Function() _reloj;

  /// El catálogo que entrega el «servidor».
  static const catalogo = [
    'puntualidad',
    'comunicacion',
    'orden_lote',
    'acceso_lote',
    'claridad_pedido',
  ];

  /// Simula que no hay señal: todo falla con [SinConexion].
  bool sinRed = false;

  /// Simula un plazo vencido: no se puede calificar.
  bool plazoVencido = false;

  final dadas = <int, CalificacionDada>{};

  @override
  Future<EstadoCalificacionCliente> estado(int solicitudId) async {
    await Future<void>.delayed(latencia);
    if (sinRed) throw const SinConexion();
    final dada = dadas[solicitudId];
    return EstadoCalificacionCliente(
      puedeCalificar: dada == null && !plazoVencido,
      plazoDias: 7,
      venceEn: _reloj().add(Duration(days: plazoVencido ? -1 : 7)),
      etiquetas: catalogo,
      nombreCliente: 'Marcelo Vaca',
      calificacion: dada,
    );
  }

  @override
  Future<CalificacionDada> calificar(
    int solicitudId, {
    required int estrellas,
    Set<String> etiquetas = const {},
    String? comentario,
  }) async {
    await Future<void>.delayed(latencia);
    if (sinRed) throw const SinConexion();
    if (dadas.containsKey(solicitudId)) {
      throw const OperacionRechazada(
        'Ya calificaste al cliente en este trabajo.',
        codigo: 409,
      );
    }
    if (plazoVencido) {
      throw const OperacionRechazada(
        'Pasó el plazo para calificar a este cliente.',
        codigo: 422,
      );
    }
    final texto = comentario?.trim();
    return dadas[solicitudId] = CalificacionDada(
      estrellas: estrellas,
      etiquetas: etiquetas.toList(),
      comentario: texto == null || texto.isEmpty ? null : texto,
      creadaEn: _reloj(),
    );
  }
}
