import '../../../nucleo/cuenta/mis_datos/data/mapeo_mis_datos_cuenta.dart';
import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import '../domain/mis_datos_repositorio.dart';

class MisDatosProveedorDemo implements MisDatosProveedorRepositorio {
  String? _empresa = 'Agroservicios del Sur';

  @override
  Future<void> guardarEmpresa(String? empresa) async => _empresa = empresa;

  @override
  Future<MisDatos> cargar() async => mapearMisDatosCuenta({
    'tipo_cuenta': 'proveedor',
    'username': 'mamani',
    'nombre_completo': 'Mamani Agroservicios',
    'nombres': 'Rodrigo',
    'apellidos': 'Mamani Cruz',
    'documento_identidad': {'tipo': 'ci', 'numero': '7894561 SC'},
    'telefono': '+591 7654 3210',
    'telefono_verificado': false,
    'correo_respaldo': 'mamani@example.com',
    'registrado_en': '2026-09-28T12:00:00Z',
    'aprobacion': {
      'estado': 'aprobado',
      'motivo': null,
      'aprobado_en': '2026-10-02T14:00:00Z',
    },
    'verificacion': {
      'documentos_faltantes': <String>[],
      'verificada_por_oficina': false,
    },
    'cliente': null,
    'proveedor': {
      'rol': 'titular',
      'tipo': 'independiente',
      'razon_social': 'Mamani Agroservicios',
      'documento_fiscal': '4587123 SC',
      'empresa': _empresa,
    },
    'edicion': {
      'empresa': {'editable': true, 'motivo': null},
    },
  });
}
