import '../../cuenta/mis_datos/data/mapeo_mis_datos_cuenta.dart';
import '../../cuenta/mis_datos/domain/mis_datos.dart';
import '../../cuenta/mis_datos/domain/mis_datos_repositorio.dart';
import '../../ui/componentes/encabezado_de_marca.dart';
import 'datos_demo.dart';

/// «Mis datos» de demostración: la misma respuesta de
/// `/api/cuenta/mis-datos` que daría el servidor para cada tipo de cuenta.
class MisDatosDemo implements MisDatosRepositorio {
  MisDatosDemo(this._rol)
    : _empresa = _rol == RolApp.cliente ? null : 'Agroservicios del Sur';

  final RolApp _rol;
  String? _empresa;

  @override
  Future<void> guardarEmpresa(String? empresa) async => _empresa = empresa;

  @override
  Future<MisDatos> cargar() async =>
      mapearMisDatosCuenta(_rol == RolApp.cliente ? _cliente() : _operador());

  Map<String, Object?> _cliente() => {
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
  };

  Map<String, Object?> _operador() => {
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
  };
}
