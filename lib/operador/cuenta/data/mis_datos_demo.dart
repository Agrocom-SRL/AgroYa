import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import '../domain/mis_datos_repositorio.dart';
import 'mapeo_mis_datos.dart';

class MisDatosProveedorDemo implements MisDatosProveedorRepositorio {
  @override
  Future<MisDatos> cargar() async => mapearMisDatosProveedor(
    {'name': 'Mamani Agroservicios', 'username': 'mamani'},
    {
      'tipo': 'independiente',
      'razon_social': 'Mamani Agroservicios',
      'documento_fiscal': '4587123 SC',
      'telefono': '+591 7654 3210',
      'estado': 'aprobado',
      'aprobado_en': '2026-10-02T10:00:00Z',
    },
  );
}
