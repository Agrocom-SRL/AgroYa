import '../../../nucleo/calificar/domain/calificacion.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/paginacion/pagina_demo.dart';
import '../../demo/almacen_demo_cliente.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../domain/calificacion_repositorio.dart';
import '../domain/fuente_proveedor.dart';

class CalificacionDemo implements CalificacionRepositorio {
  CalificacionDemo(
    this._almacen, {
    this.latencia = const Duration(milliseconds: 400),
  });

  final AlmacenDemoCliente _almacen;
  final Duration latencia;

  @override
  Future<void> calificarProveedor({
    required String servicioId,
    required int puntaje,
    Set<EtiquetaCalificacion> etiquetas = const {},
    String? comentario,
  }) async {
    await Future<void>.delayed(latencia);
    _almacen.exigirRed();
    final servicio = _almacen.porId(servicioId);
    if (servicio == null || servicio.puntajeDelCliente != null) return;
    _almacen.calificaciones[servicioId] = CalificacionEmitida(
      servicioId: servicioId,
      puntaje: puntaje,
      etiquetas: Set.unmodifiable(etiquetas),
      comentario: comentario,
      fecha: _almacen.datos.ahora,
    );
    _almacen.reemplazar(
      servicio.copiarCon(
        puntajeDelCliente: puntaje,
        estado: EstadoSolicitud.calificada,
        calificacion: const CalificacionDeSolicitud(yaCalifico: true),
      ),
    );
  }

  @override
  Future<EstadoCalificacion> estado(String servicioId) async {
    _almacen.exigirRed();
    final servicio = _almacen.porId(servicioId);
    final dada = await emitida(servicioId);
    return EstadoCalificacion(
      puedeCalificar: dada == null,
      venceEn: _almacen.datos.ahora.add(const Duration(days: 7)),
      plazoDias: 7,
      etiquetas: const [
        'puntualidad',
        'cobertura_pareja',
        'comunicacion',
        'cuidado_entorno',
        'orden_lote',
      ],
      nombre: servicio?.nombreProveedor,
      calificacion: dada == null
          ? null
          : CalificacionDada(
              estrellas: dada.puntaje,
              etiquetas: [
                for (final e in dada.etiquetas) FuenteProveedor.codigo(e),
              ],
              comentario: dada.comentario,
              creadaEn: dada.fecha,
            ),
    );
  }

  @override
  Future<CalificacionEmitida?> emitida(String servicioId) async {
    _almacen.exigirRed();
    final guardada = _almacen.calificaciones[servicioId];
    if (guardada != null) return guardada;
    final servicio = _almacen.porId(servicioId);
    final puntaje = servicio?.puntajeDelCliente;
    if (servicio == null || puntaje == null) return null;
    return CalificacionEmitida(
      servicioId: servicioId,
      puntaje: puntaje,
      etiquetas: puntaje >= 5
          ? const {
              EtiquetaCalificacion.puntualidad,
              EtiquetaCalificacion.coberturaPareja,
            }
          : const {EtiquetaCalificacion.comunicacion},
      fecha: servicio.ventanaDesde.add(const Duration(days: 1)),
    );
  }

  /// Como `GET /api/clientes/mi/calificaciones`: el resumen y las reseñas
  /// que dejaron los operadores (ADR 0051 de `agroya-web`), las más recientes
  /// primero. Los autores son operadores y empresas ficticios de los datos demo.
  @override
  Future<ResumenCalificaciones> recibidas({int pagina = 1}) async {
    final lista = _almacen.datos.calificacionesDelCliente;
    final suma = lista.fold<int>(0, (a, c) => a + c.puntaje);
    final ordenadas = [...lista]..sort((a, b) => b.fecha.compareTo(a.fecha));
    return ResumenCalificaciones(
      promedio: lista.isEmpty ? 0 : suma / lista.length,
      total: lista.length,
      porPuntaje: {
        for (var p = 5; p >= 1; p--)
          p: lista.where((c) => c.puntaje == p).length,
      },
      recientes: PaginaDemo.de(ordenadas, pagina),
      paginas: PaginaDemo.paginas(ordenadas.length),
    );
  }
}
