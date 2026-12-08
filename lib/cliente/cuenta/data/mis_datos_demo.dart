import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import '../../../nucleo/marketplace/demo/datos_demo.dart';
import '../domain/mis_datos_repositorio.dart';
import 'mapeo_mis_datos.dart';

class MisDatosClienteDemo implements MisDatosClienteRepositorio {
  @override
  Future<MisDatos> cargar() async => mapearMisDatosCliente(
    {'name': DatosDemo.clienteNombre, 'username': 'hugo.antelo'},
    {
      'tipo': 'empresa',
      'razon_social': DatosDemo.clienteEmpresa,
      'documento_fiscal': '1029384027',
      'telefono': '+591 7712 3456',
      'estado': 'aprobado',
    },
  );
}
