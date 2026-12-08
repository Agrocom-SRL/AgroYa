import 'package:agroya/nucleo/paginacion/pagina_demo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/perfil/domain/perfil_repositorio.dart';

class PerfilDemo implements PerfilRepositorio {
  PerfilDemo(this._almacen);

  final AlmacenDemoProveedor _almacen;

  @override
  Future<Proveedor> perfil() async => _almacen.operador;

  @override
  Future<List<HectareasMensuales>> hectareasPorMes() async =>
      _almacen.datos.hectareasMensuales;

  @override
  Future<List<Servicio>> historial() async => [
    for (final s in _almacen.datos.servicios)
      if (s.estado == EstadoServicio.completado &&
          s.proveedor?.id == _almacen.operador.id)
        s,
  ];

  @override
  Future<MetricasProveedor> metricas() async => _almacen.datos.metricasOperador;

  @override
  Future<ResumenCalificaciones> calificaciones({int pagina = 1}) async {
    final todo = _almacen.datos.calificacionesDelOperador;
    return ResumenCalificaciones(
      promedio: todo.promedio,
      total: todo.total,
      porPuntaje: todo.porPuntaje,
      recientes: PaginaDemo.de(todo.recientes, pagina),
      paginas: PaginaDemo.paginas(todo.recientes.length),
    );
  }
}
