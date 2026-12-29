import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/data/mapeo_mis_datos_cuenta.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos_repositorio.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';

/// «Mis datos» de demostración: la misma respuesta de
/// `/api/cuenta/mis-datos` que daría el servidor. Cada app registra la suya
/// ([MisDatosDemo.cliente] o [MisDatosDemo.operador]).
class MisDatosDemo implements MisDatosRepositorio {
  MisDatosDemo.cliente({this.personales}) : _respuesta = _cliente;

  MisDatosDemo.operador({this.personales}) : _respuesta = _operador;

  final Map<String, Object?> Function() _respuesta;

  /// Los datos editables de la demo: un cambio de nombre se ve aquí.
  final DatosPersonales Function()? personales;

  @override
  Future<MisDatos> cargar() async {
    final editados = personales?.call();
    return mapearMisDatosCuenta({
      ..._respuesta(),
      if (editados != null) ...{
        'nombres': editados.nombres,
        'apellidos': editados.apellidos,
      },
    });
  }
}

Map<String, Object?> _cliente() => {
  'tipo_cuenta': 'cliente',
  'username': 'hugo.antelo',
  'nombre_completo': DatosDemo.clienteNombre,
  'nombres': DatosDemo.clienteNombres,
  'apellidos': DatosDemo.clienteApellidos,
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
  'cliente': {'nombre': DatosDemo.clienteNombre},
  'proveedor': null,
};

Map<String, Object?> _operador() => {
  'tipo_cuenta': 'proveedor',
  'username': 'mamani',
  'nombre_completo': DatosDemo.operadorNombre,
  'nombres': DatosDemo.operadorNombres,
  'apellidos': DatosDemo.operadorApellidos,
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
    'nombre': DatosDemo.operadorNombre,
  },
};
