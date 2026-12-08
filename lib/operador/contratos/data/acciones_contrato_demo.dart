import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';

/// Calificar al cliente en memoria para el modo demo (ADR 0010).
class AccionesContratoDemo implements AccionesContratoRepositorio {
  AccionesContratoDemo({this.latencia = const Duration(milliseconds: 400)});

  final Duration latencia;

  /// Simula que no hay señal: las acciones fallan con [SinConexion].
  bool sinRed = false;

  final calificados = <int, int>{};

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
