import '../../../../api/marketplace_http.dart';
import '../domain/contrato.dart';
import 'mapeo_contrato.dart';

/// Los contratos del proveedor contra la API, en línea y sin copia local:
/// `GET /api/proveedores/mi/servicios` devuelve `{"servicios": [...]}`.
class ContratosRed implements ContratosRepositorio {
  ContratosRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<List<Contrato>> listar() async {
    final r = await _http.obtener('/api/proveedores/mi/servicios');
    final lista = r['servicios'];
    return [
      if (lista is List)
        for (final s in lista)
          if (s is Map && s['id'] is num)
            MapeoContrato.contrato(Map<String, dynamic>.from(s)),
    ];
  }
}
