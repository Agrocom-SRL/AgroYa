import 'package:agroya/nucleo/cuenta/mis_datos/data/mapeo_mis_datos_cuenta.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _base() => {
  'tipo_cuenta': 'cliente',
  'username': 'agro.sanrafael',
  'nombre_completo': 'Rosario Antelo Vaca',
  'nombres': 'Rosario',
  'apellidos': 'Antelo Vaca',
  'documento_identidad': {'tipo': 'ci', 'numero': '4561237 SC'},
  'telefono': '+59176543210',
  'telefono_verificado': true,
  'correo_respaldo': 'rosario@example.com',
  'registrado_en': '2026-12-08T12:00:00Z',
  'aprobacion': {
    'estado': 'aprobado',
    'motivo': null,
    'aprobado_en': '2026-12-09T12:00:00Z',
  },
  'verificacion': {
    'documentos_faltantes': ['selfie', 'documento_identidad'],
    'verificada_por_oficina': true,
  },
  'cliente': {'nombre': 'Rosario Antelo Vaca'},
  'proveedor': null,
};

DatoCuenta? _dato(MisDatos m, String etiqueta) {
  for (final g in m.grupos) {
    for (final d in g.datos) {
      if (d.etiqueta == etiqueta) return d;
    }
  }
  return null;
}

Map<String, dynamic> _proveedor(String tipo) => {
  ..._base(),
  'tipo_cuenta': 'proveedor',
  'cliente': null,
  'proveedor': {
    'rol': 'titular',
    'tipo': tipo,
    'nombre': 'Rosario Antelo Vaca',
  },
};

void main() {
  test('cliente: identidad y contacto, sin sección de cuenta', () {
    final m = mapearMisDatosCuenta(_base());
    expect(m.grupos.map((g) => g.titulo), ['Identidad', 'Contacto']);
    expect(_dato(m, 'Nombre completo')!.valor, 'Rosario Antelo Vaca');
    expect(_dato(m, 'Cédula de identidad')!.valor, '4561237 SC');
    expect(_dato(m, 'Celular')!.valor, '+59176543210');
    expect(_dato(m, 'Correo electrónico')!.valor, 'rosario@example.com');
    for (final quitado in [
      'Tipo',
      'Usuario',
      'Estado',
      'Te falta',
      'Registrada el',
    ]) {
      expect(_dato(m, quitado), isNull, reason: quitado);
    }
  });

  test('operador independiente: solo el tipo de proveedor, sin rol', () {
    final m = mapearMisDatosCuenta(_proveedor('independiente'));
    expect(m.grupos.last.titulo, 'Operador');
    expect(m.grupos.last.datos.map((d) => d.etiqueta), ['Tipo de proveedor']);
    expect(_dato(m, 'Tipo de proveedor')!.valor, 'Operador independiente');
  });

  test('dueño de drones: solo el tipo de proveedor', () {
    final m = mapearMisDatosCuenta(_proveedor('tercero'));
    expect(m.grupos.last.datos.map((d) => d.etiqueta), ['Tipo de proveedor']);
    expect(_dato(m, 'Tipo de proveedor')!.valor, 'Dueño de drones');
  });

  test('sin nombres separados usa el nombre completo', () {
    final m = mapearMisDatosCuenta({
      ..._base(),
      'nombres': null,
      'apellidos': null,
    });
    expect(_dato(m, 'Nombre completo')!.valor, 'Rosario Antelo Vaca');
  });
}
