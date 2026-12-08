import '../../../nucleo/api/marketplace_http.dart';
import '../../../nucleo/cuenta/mis_datos/data/mapeo_mis_datos_cuenta.dart';
import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../domain/mis_datos_repositorio.dart';
import 'mapeo_mis_datos.dart';

/// `GET /api/cuenta/mis-datos` (una sola llamada). Si el servidor aún no tiene
/// la ruta (`404`), lee como antes: `GET /api/auth/sesion` y `GET /api/proveedores/mi`.
class MisDatosProveedorRed implements MisDatosProveedorRepositorio {
  MisDatosProveedorRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<MisDatos> cargar() async {
    try {
      final r = await _http.obtener('/api/cuenta/mis-datos');
      final datos = r['datos'];
      if (datos is! Map) {
        throw const OperacionRechazada(
          'No pudimos leer los datos de tu cuenta.',
        );
      }
      return mapearMisDatosCuenta(datos);
    } on OperacionRechazada catch (e) {
      if (e.codigo != 404) rethrow;
    }
    return _lecturaAnterior();
  }

  Future<MisDatos> _lecturaAnterior() async {
    final sesion = await _http.obtener('/api/auth/sesion');
    final ficha = await _http.obtener('/api/proveedores/mi');
    final usuario = sesion['usuario'];
    final proveedor = ficha['proveedor'];
    if (usuario is! Map || proveedor is! Map) {
      throw const OperacionRechazada('No pudimos leer los datos de tu cuenta.');
    }
    return mapearMisDatosProveedor(usuario, proveedor);
  }
}
