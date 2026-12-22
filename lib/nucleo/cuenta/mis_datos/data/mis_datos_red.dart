import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos_repositorio.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/data/mapeo_mis_datos_cuenta.dart';

/// `GET /api/cuenta/mis-datos` (una sola llamada) y `PATCH` de la empresa,
/// para las dos apps.
class MisDatosRed implements MisDatosRepositorio {
  MisDatosRed(this._http);

  final MarketplaceHttp _http;

  @override
  Future<MisDatos> cargar() async {
    final r = await _http.obtener('/api/cuenta/mis-datos');
    final datos = r['datos'];
    if (datos is! Map) {
      throw const OperacionRechazada('No pudimos leer los datos de tu cuenta.');
    }
    return mapearMisDatosCuenta(datos);
  }

  @override
  Future<void> guardarEmpresa(String? empresa) async {
    await _http.parchar('/api/cuenta/mis-datos', datos: {'empresa': empresa});
  }
}
