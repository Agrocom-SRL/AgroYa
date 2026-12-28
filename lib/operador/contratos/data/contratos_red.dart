import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/data/mapeo_contrato.dart';

/// Los contratos del proveedor contra la API, en línea y sin copia local:
/// `GET /api/proveedores/mi/servicios` devuelve `{"servicios": [...]}`.
class ContratosRed implements ContratosRepositorio {
  ContratosRed(this._http, [UbicacionesRed? ubicaciones])
    : _ubicaciones = ubicaciones ?? UbicacionesRed(_http);

  final MarketplaceHttp _http;

  /// Nombres de departamentos y provincias para mostrar dónde queda el lote.
  final UbicacionesRed _ubicaciones;

  @override
  Future<List<Contrato>> listar() async {
    final ubicaciones = await _ubicaciones.cargar();
    final r = await _http.obtener('/api/proveedores/mi/servicios');
    final lista = r['servicios'];
    return [
      if (lista is List)
        for (final s in lista)
          if (s is Map && s['id'] is num)
            MapeoContrato.contrato(Map<String, dynamic>.from(s), ubicaciones),
    ];
  }

  @override
  Future<Contrato?> trabajoPorSolicitud(int solicitudId) async =>
      (await listar()).where((c) => c.id == solicitudId).firstOrNull;

  @override
  Future<void> finalizar(int solicitudId) =>
      _http.enviar('/api/solicitudes/$solicitudId/finalizar');
}
