import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';

/// Rescindir y calificar al cliente en memoria para el modo demo (ADR 0010).
/// Responde como el servidor: un contrato ya rescindido da `409`.
class AccionesContratoDemo implements AccionesContratoRepositorio {
  AccionesContratoDemo({
    this.latencia = const Duration(milliseconds: 400),
    this.alRescindir,
  });

  final Duration latencia;

  /// Avisa a quien guarda los servicios que el contrato dejó de estar activo.
  final void Function(int solicitudId)? alRescindir;

  /// Simula que no hay señal: las acciones fallan con [SinConexion].
  bool sinRed = false;

  final rescindidos = <int, String>{};
  final calificados = <int, int>{};

  @override
  Future<void> rescindir(int solicitudId, {required String motivo}) async {
    await Future<void>.delayed(latencia);
    if (sinRed) throw const SinConexion();
    if (rescindidos.containsKey(solicitudId)) {
      throw const OperacionRechazada(
        'Este trabajo ya no se puede rescindir.',
        codigo: 409,
        motivo: 'estado_no_permite_rescindir',
      );
    }
    rescindidos[solicitudId] = motivo.trim();
    alRescindir?.call(solicitudId);
  }

  @override
  Future<void> calificarCliente(
    int solicitudId, {
    required int estrellas,
    Set<EtiquetaCliente> etiquetas = const {},
    String? comentario,
  }) async {
    await Future<void>.delayed(latencia);
    if (sinRed) throw const SinConexion();
    calificados.putIfAbsent(solicitudId, () => estrellas);
  }
}
