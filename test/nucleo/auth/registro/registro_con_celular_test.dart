// El dominio del registro es uno solo para las dos apps (ADR 0060, fase 1a).

import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los datos del registro no se imprimen', () {
    final datos = DatosRegistroConCelular(
      token: const TokenDeVerificacion('secreto'),
      nombre: 'Ana',
      apellido: 'Rojas',
      aceptacion: const AceptacionLegal(
        terminosVersion: '1',
        privacidadVersion: '1',
      ),
      cedula: '1234567 LP',
    );

    expect('$datos', 'DatosRegistroConCelular(•••)');
    expect('$datos', isNot(contains('Ana')));
  });

  test('el resultado lleva la sesión y lo que sigue de cada app', () {
    const r = RegistroConCelularResultado<String, List<int>>(
      sesion: 'sesion',
      siguiente: [1],
    );

    expect(r.sesion, 'sesion');
    expect(r.siguiente, [1]);
  });

  test('cada falla se nombra por su tipo, sin mensaje', () {
    const fallas = <RegistroConCelularFalla>[
      RegistroTokenInvalido(),
      RegistroCuentaYaRegistrada(),
      RegistroDemasiadosIntentos(esperaSegundos: 30),
      RegistroNoDisponible(),
      RegistroSinConexion(),
      RegistroDesconocido(),
    ];

    expect(fallas.map((f) => '$f'), [
      'RegistroTokenInvalido',
      'RegistroCuentaYaRegistrada',
      'RegistroDemasiadosIntentos',
      'RegistroNoDisponible',
      'RegistroSinConexion',
      'RegistroDesconocido',
    ]);
  });
}
