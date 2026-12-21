import '../../../nucleo/cuenta/mis_datos/data/mapeo_mis_datos_cuenta.dart';
import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import '../../../nucleo/marketplace/demo/datos_demo.dart';
import '../domain/mis_datos_repositorio.dart';

class MisDatosClienteDemo implements MisDatosClienteRepositorio {
  String? _empresa;

  @override
  Future<void> guardarEmpresa(String? empresa) async => _empresa = empresa;

  @override
  Future<MisDatos> cargar() async => mapearMisDatosCuenta({
    'tipo_cuenta': 'cliente',
    'username': 'hugo.antelo',
    'nombre_completo': DatosDemo.clienteNombre,
    'nombres': 'Hugo',
    'apellidos': 'Antelo Vaca',
    'documento_identidad': {'tipo': 'ci', 'numero': '4561237 SC'},
    'telefono': '+591 7712 3456',
    'telefono_verificado': false,
    'correo_respaldo': 'hugo.antelo@example.com',
    'registrado_en': '2026-09-15T12:00:00Z',
    'aprobacion': {
      'estado': 'aprobado',
      'motivo': null,
      'aprobado_en': '2026-09-16T12:00:00Z',
    },
    'verificacion': {
      'documentos_faltantes': <String>[],
      'verificada_por_oficina': false,
    },
    'cliente': {
      'tipo': 'empresa',
      'razon_social': DatosDemo.clienteEmpresa,
      'documento_fiscal': '1029384027',
      'empresa': _empresa,
    },
    'proveedor': null,
    'edicion': {
      'empresa': {'editable': true, 'motivo': null},
    },
  });
}
