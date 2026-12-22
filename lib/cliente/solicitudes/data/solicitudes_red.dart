import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/precio/justificacion_precio.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import '../../red/fuente_solicitudes.dart';
import '../../red/mapeo_solicitud.dart';
import '../domain/resumen_solicitudes.dart';
import '../domain/solicitud.dart';
import '../domain/solicitudes_repositorio.dart';

/// Solicitudes del cliente contra la API (`/api/solicitudes`).
class SolicitudesRed implements SolicitudesRepositorio {
  SolicitudesRed(this._http, this._fuente);

  final MarketplaceHttp _http;
  final FuenteSolicitudes _fuente;

  @override
  Stream<List<Solicitud>> observar() => _fuente.observar();

  @override
  Future<PaginaSolicitudes> pagina({Object? desde}) =>
      _fuente.pagina((desde as int?) ?? 1);

  @override
  Stream<void> get alCambiar => _fuente.alCambiar;

  @override
  Future<Solicitud?> porId(String id) => _fuente.detalle(id);

  @override
  Future<void> refrescar() => _fuente.invalidar();

  @override
  Future<void> cambiarPrecio(
    String id,
    Decimal precioHa, {
    String? justificacion,
  }) async {
    final nota = JustificacionPrecio.normalizar(justificacion);
    await _http.enviar(
      '/api/solicitudes/$id/precio',
      datos: {
        'precio_ha_propuesto': '$precioHa',
        'justificacion_precio': ?nota,
      },
    );
    await _fuente.invalidar();
  }

  @override
  Future<void> cancelar(String id, String motivo) async {
    await _http.enviar(
      '/api/solicitudes/$id/cancelar',
      datos: {'motivo': motivo.trim()},
    );
    await _fuente.invalidar();
  }

  @override
  Future<void> renovar(String id) async {
    await _http.enviar('/api/solicitudes/$id/renovar');
    await _fuente.invalidar();
  }

  @override
  Future<void> finalizar(String id) async {
    await _http.enviar('/api/solicitudes/$id/finalizar');
    await _fuente.invalidar();
  }

  @override
  Future<void> rescindir(String id, String motivo) async {
    await _http.enviar(
      '/api/solicitudes/$id/rescindir',
      datos: {'motivo': motivo.trim()},
    );
    await _fuente.invalidar();
  }

  @override
  Future<Solicitud> editar(String id, CambiosSolicitud c) async {
    final r = await _http.parchar(
      '/api/solicitudes/$id',
      datos: {
        if (c.hectareas != null) 'hectareas_solicitadas': '${c.hectareas}',
        if (c.cultivo != null) 'cultivo': c.cultivo!.trim(),
        if (c.productoIndicado != null)
          'producto_indicado': c.productoIndicado!.trim(),
        if (c.ventanaDesde != null)
          'ventana_desde': MapeoSolicitud.diaApi(c.ventanaDesde!),
        if (c.ventanaHasta != null)
          'ventana_hasta': MapeoSolicitud.diaApi(c.ventanaHasta!),
        if (c.observaciones != null) 'observaciones': c.observaciones!.trim(),
        if (c.precioHa != null) 'precio_ha_propuesto': '${c.precioHa}',
        if (c.justificacionPrecio != null)
          'justificacion_precio': c.justificacionPrecio!.trim(),
        if (c.terrenoId != null) 'terreno_id': int.parse(c.terrenoId!),
        if (c.tipoAplicacion != null) 'tipo_aplicacion': c.tipoAplicacion,
        if (c.tipoInsumo != null) 'tipo_insumo': c.tipoInsumo,
        if (c.productos != null) 'productos': c.productos,
        if (c.numeroAplicaciones != null)
          'numero_aplicaciones': c.numeroAplicaciones,
        if (c.aportaProducto != null) 'aporta_producto': c.aportaProducto,
        if (c.urgente != null) 'urgente': c.urgente,
        if (c.fechaLimite != null)
          'fecha_limite': MapeoSolicitud.diaApi(c.fechaLimite!),
        if (c.motivoUrgencia != null) 'motivo_urgencia': c.motivoUrgencia,
        if (c.limpieza != null) 'limpieza': c.limpieza,
        if (c.disposicionLotes != null) 'disposicion_lotes': c.disposicionLotes,
        if (c.quitarDisposicionLotes) 'disposicion_lotes': null,
      },
    );
    final editada = r['solicitud'];
    if (editada is! Map) {
      throw const OperacionRechazada('No pudimos guardar los cambios.');
    }
    final solicitud = await _fuente.armar(Map<String, dynamic>.from(editada));
    await _fuente.invalidar();
    return solicitud;
  }

  @override
  Future<Solicitud> republicar(String id, {bool publicar = true}) async {
    final r = await _http.enviar(
      '/api/solicitudes/$id/republicar',
      datos: publicar ? null : {'publicar': false},
    );
    final nueva = r['solicitud'];
    if (nueva is! Map) {
      throw const OperacionRechazada(
        'No pudimos volver a publicar la solicitud.',
      );
    }
    final solicitud = await _fuente.armar(Map<String, dynamic>.from(nueva));
    await _fuente.invalidar();
    return solicitud;
  }
}
