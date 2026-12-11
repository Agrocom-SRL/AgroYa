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
  'cliente': {
    'tipo': 'empresa',
    'razon_social': 'San Rafael SRL',
    'documento_fiscal': '1029384027',
  },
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

void main() {
  test('cliente: identidad, contacto, cuenta y bloque propio', () {
    final m = mapearMisDatosCuenta(_base());
    expect(m.grupos.map((g) => g.titulo), [
      'Identidad',
      'Contacto',
      'Cuenta',
      'Cliente',
    ]);
    expect(_dato(m, 'Nombres')!.valor, 'Rosario');
    expect(_dato(m, 'Apellidos')!.valor, 'Antelo Vaca');
    expect(_dato(m, 'Cédula de identidad')!.valor, '4561237 SC');
    expect(_dato(m, 'Correo de respaldo')!.valor, 'rosario@example.com');
    expect(_dato(m, 'Registrada el')!.valor, '8 de diciembre de 2026');
    expect(_dato(m, 'Aprobada el')!.valor, '9 de diciembre de 2026');
    expect(_dato(m, 'Verificada')!.valor, 'Verificada por la oficina');
    expect(_dato(m, 'Te falta')!.valor, 'selfie, documento de identidad');
    expect(_dato(m, 'Tipo')!.valor, 'Empresa');
    expect(_dato(m, 'Empresa')!.valor, 'San Rafael SRL');
    expect(_dato(m, 'Documento fiscal')!.valor, '1029384027');
  });

  test('el teléfono nunca se muestra como verificado', () {
    final m = mapearMisDatosCuenta(_base());
    final textos = [
      for (final g in m.grupos)
        for (final d in g.datos) '${d.etiqueta} ${d.valor} ${d.nota}',
    ].join(' ').toLowerCase();
    expect(textos.contains('verificado'), isFalse);
    expect(_dato(m, 'Teléfono')!.valor, '+59176543210');
  });

  test('operador de empresa: rol, tipo y empresa', () {
    final m = mapearMisDatosCuenta({
      ..._base(),
      'tipo_cuenta': 'proveedor',
      'cliente': null,
      'proveedor': {
        'rol': 'operador',
        'tipo': 'propio',
        'razon_social': 'Agrocom SRL',
        'documento_fiscal': null,
      },
    });
    expect(m.grupos.last.titulo, 'Operador');
    expect(_dato(m, 'Rol')!.valor, 'Operador de empresa');
    expect(_dato(m, 'Tipo de proveedor')!.valor, 'Operador de Agrocom');
    expect(_dato(m, 'Empresa')!.valor, 'Agrocom SRL');
    expect(_dato(m, 'Documento fiscal')!.sinRegistrar, isTrue);
  });

  test('nulos: una fila Nombre y todo «Sin registrar»', () {
    final m = mapearMisDatosCuenta({
      ..._base(),
      'nombres': null,
      'apellidos': null,
      'documento_identidad': null,
      'correo_respaldo': null,
      'registrado_en': null,
      'aprobacion': {'estado': 'pendiente', 'motivo': 'Falta la selfie'},
      'verificacion': {
        'documentos_faltantes': [],
        'verificada_por_oficina': null,
      },
    });
    expect(_dato(m, 'Nombre')!.valor, 'Rosario Antelo Vaca');
    expect(_dato(m, 'Nombres'), isNull);
    expect(_dato(m, 'Documento de identidad')!.sinRegistrar, isTrue);
    expect(_dato(m, 'Correo de respaldo')!.sinRegistrar, isTrue);
    expect(_dato(m, 'Registrada el')!.sinRegistrar, isTrue);
    expect(_dato(m, 'Verificada'), isNull);
    expect(_dato(m, 'Te falta'), isNull);
    expect(_dato(m, 'Estado')!.nota, 'Motivo: Falta la selfie');
  });

  test('tipos de documento', () {
    String etiqueta(String tipo) => _dato(
      mapearMisDatosCuenta({
        ..._base(),
        'documento_identidad': {'tipo': tipo, 'numero': '1'},
      }),
      tipo == 'pasaporte' ? 'Pasaporte' : 'Licencia de conducir',
    )!.etiqueta;
    expect(etiqueta('pasaporte'), 'Pasaporte');
    expect(etiqueta('licencia_conducir'), 'Licencia de conducir');
  });
}
