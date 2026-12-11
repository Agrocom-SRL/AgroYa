import '../../../nucleo/calificar/domain/calificacion.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import 'calificacion_repositorio.dart';

/// Calificar al proveedor de un servicio con la página compartida: liga el
/// repositorio del cliente a un servicio.
class FuenteProveedor implements FuenteCalificar {
  FuenteProveedor(this._repositorio, this._servicioId);

  final CalificacionRepositorio _repositorio;
  final String _servicioId;

  static const _codigos = {
    EtiquetaCalificacion.puntualidad: 'puntualidad',
    EtiquetaCalificacion.coberturaPareja: 'cobertura_pareja',
    EtiquetaCalificacion.comunicacion: 'comunicacion',
    EtiquetaCalificacion.cuidadoDelEntorno: 'cuidado_entorno',
    EtiquetaCalificacion.ordenEnElLote: 'orden_lote',
  };

  /// El código del catálogo del servidor de una etiqueta.
  static String codigo(EtiquetaCalificacion e) => _codigos[e]!;

  @override
  Future<EstadoCalificacion> estado() => _repositorio.estado(_servicioId);

  @override
  Future<CalificacionDada> calificar({
    required int estrellas,
    Set<String> etiquetas = const {},
    String? comentario,
  }) async {
    final elegidas = {
      for (final e in _codigos.entries)
        if (etiquetas.contains(e.value)) e.key,
    };
    await _repositorio.calificarProveedor(
      servicioId: _servicioId,
      puntaje: estrellas,
      etiquetas: elegidas,
      comentario: comentario,
    );
    final texto = comentario?.trim();
    return CalificacionDada(
      estrellas: estrellas,
      etiquetas: [for (final e in elegidas) codigo(e)],
      comentario: texto == null || texto.isEmpty ? null : texto,
      creadaEn: DateTime.now(),
    );
  }
}
