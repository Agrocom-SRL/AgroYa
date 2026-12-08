import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../red/cliente_http.dart';
import '../domain/mis_datos_repositorio.dart';
import 'mapeo_mis_datos.dart';

/// `GET /api/auth/sesion` y `GET /api/clientes/mi`.
class MisDatosClienteRed implements MisDatosClienteRepositorio {
  MisDatosClienteRed(this._http);

  final ClienteHttp _http;

  @override
  Future<MisDatos> cargar() async {
    final sesion = await _http.obtener('/api/auth/sesion');
    final ficha = await _http.obtener('/api/clientes/mi');
    final usuario = sesion['usuario'];
    final cliente = ficha['cliente'];
    if (usuario is! Map || cliente is! Map) {
      throw const OperacionRechazada('No pudimos leer los datos de tu cuenta.');
    }
    return mapearMisDatosCliente(usuario, cliente);
  }
}
