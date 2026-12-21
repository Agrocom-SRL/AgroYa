// Capa de datos del registro del operador con celular (T15, ADR 0045):
// `POST /api/proveedores/registro-por-celular` con fixtures de
// `test/fixtures/api_operador/`.

import 'dart:convert';
import 'dart:io';

import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/acceso/data/acceso_proveedor_red.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:flutter_test/flutter_test.dart';

import '../cliente/red/dobles_red.dart';

const _ruta = '/api/proveedores/registro-por-celular';

Object? _cuerpoDe(String nombre) =>
    ((jsonDecode(
              File(
                'test/fixtures/api_operador/$nombre.json',
              ).readAsStringSync(),
            )
            as Map)['respuesta']
        as Map)['cuerpo'];

Map<String, dynamic> _ok() => Map<String, dynamic>.from(
  _cuerpoDe('proveedores-registro-celular')! as Map,
);

class _AlmacenQueFalla extends TokenEnMemoria {
  @override
  Future<void> guardarToken(String nuevo) async =>
      throw StateError('almacenamiento roto');
}

const _datos = DatosRegistroConCelular(
  token: TokenDeVerificacion('tok-ficticio-0001'),
  nombre: ' Rosa ',
  apellido: 'Ejemplo',
  aceptacion: AceptacionLegal(
    terminosVersion: '2026-2',
    privacidadVersion: '2026-2',
  ),
);

void main() {
  late EntornoRed red;
  late AccesoProveedorRed acceso;

  AccesoProveedorRed crear(EntornoRed r, TokenEnMemoria tokens) =>
      AccesoProveedorRed(
        api: r.api,
        tokenStore: tokens,
        dispositivoStore: DispositivoFijo(),
        rolesPreferidos: const ['proveedor', 'operador'],
        nombreDispositivo: 'Agrocom Operador',
      );

  setUp(() {
    red = EntornoRed(token: null);
    acceso = crear(red, red.tokens);
  });

  test('envía el cuerpo exacto, abre la sesión y guarda el token', () async {
    red.servidor.responder('POST', _ruta, codigo: 201, cuerpo: _ok());
    final r = await acceso.registrarConCelular(_datos);

    expect(red.servidor.de('POST', _ruta).single.cuerpo, {
      'token_de_verificacion': 'tok-ficticio-0001',
      'nombre': 'Rosa',
      'apellido': 'Ejemplo',
      'mayor_de_edad': true,
      'acepta_terminos_version': '2026-2',
      'acepta_privacidad_version': '2026-2',
      'uuid_dispositivo': '11111111-1111-4111-8111-111111111111',
      'nombre_dispositivo': 'Agrocom Operador',
    });
    expect(r.sesion.nombre, 'Rosa Ejemplo');
    expect(r.sesion.usuario, '');
    expect(r.sesion.rol, 'proveedor');
    expect(r.siguiente, SiguientePasoProveedor.subirDocumentos);
    expect(red.tokens.token, '1|ficticio-sesion');
  });

  test('envía el otro contacto opcional del registro (ADR 0087)', () async {
    red.servidor.responder('POST', _ruta, codigo: 201, cuerpo: _ok());
    await acceso.registrarConCelular(
      const DatosRegistroConCelular(
        token: TokenDeVerificacion('tok-ficticio-0001'),
        nombre: 'Rosa',
        apellido: 'Ejemplo',
        aceptacion: AceptacionLegal(
          terminosVersion: '2026-2',
          privacidadVersion: '2026-2',
        ),
        correo: 'rosa@correo.com',
      ),
    );

    final cuerpo = red.servidor.de('POST', _ruta).single.cuerpo as Map;
    expect(cuerpo['correo'], 'rosa@correo.com');
    expect(cuerpo.containsKey('telefono'), isFalse);
  });

  test('un siguiente_paso desconocido llega como null', () async {
    red.servidor.responder(
      'POST',
      _ruta,
      codigo: 201,
      cuerpo: _ok()..['siguiente_paso'] = 'huella',
    );
    final r = await acceso.registrarConCelular(_datos);
    expect(r.siguiente, isNull);
  });

  test('201 sin token es desconocida y no guarda nada', () async {
    red.servidor.responder(
      'POST',
      _ruta,
      codigo: 201,
      cuerpo: _ok()..remove('token'),
    );
    await expectLater(
      acceso.registrarConCelular(_datos),
      throwsA(isA<RegistroDesconocido>()),
    );
    expect(red.tokens.token, isNull);
  });

  test('201 con token vacío es desconocida y no guarda nada', () async {
    red.servidor.responder(
      'POST',
      _ruta,
      codigo: 201,
      cuerpo: _ok()..['token'] = '',
    );
    await expectLater(
      acceso.registrarConCelular(_datos),
      throwsA(isA<RegistroDesconocido>()),
    );
    expect(red.tokens.token, isNull);
  });

  test('un rol que no es de esta app es desconocida y no guarda', () async {
    red.servidor.responder(
      'POST',
      _ruta,
      codigo: 201,
      cuerpo: _ok()..['rol'] = {'id': 3, 'name': 'cliente'},
    );
    await expectLater(
      acceso.registrarConCelular(_datos),
      throwsA(isA<RegistroDesconocido>()),
    );
    expect(red.tokens.token, isNull);
  });

  test('un fallo del almacenamiento sale como falla tipada', () async {
    red.servidor.responder('POST', _ruta, codigo: 201, cuerpo: _ok());
    final a = crear(red, _AlmacenQueFalla());
    await expectLater(
      a.registrarConCelular(_datos),
      throwsA(isA<RegistroDesconocido>()),
    );
  });

  Future<void> falla<T extends RegistroConCelularFalla>(
    int codigo,
    Object? cuerpo, {
    void Function(T)? extra,
  }) async {
    red.servidor.responder('POST', _ruta, codigo: codigo, cuerpo: cuerpo);
    try {
      await acceso.registrarConCelular(_datos);
      fail('debió fallar');
    } on T catch (e) {
      extra?.call(e);
    }
    expect(red.tokens.token, isNull);
  }

  test('409 ya tiene una cuenta', () async {
    await falla<RegistroCuentaYaRegistrada>(
      409,
      _cuerpoDe('proveedores-registro-celular-ya-registrada'),
    );
  });

  test('422 token inválido', () async {
    await falla<RegistroTokenInvalido>(
      422,
      _cuerpoDe('proveedores-registro-celular-token-invalido'),
    );
  });

  test('422 versión legal desactualizada trae las vigentes', () async {
    await falla<RegistroVersionLegalDesactualizada>(
      422,
      _cuerpoDe('proveedores-registro-celular-version-legal'),
      extra: (e) => expect(e.vigentes.terminos.version, '2026-3'),
    );
  });

  test('422 de validación es desconocida', () async {
    await falla<RegistroDesconocido>(422, {
      'message': 'x',
      'errors': {
        'nombre': ['x'],
      },
    });
  });

  test('429 es demasiados intentos', () async {
    await falla<RegistroDemasiadosIntentos>(429, {'message': 'x'});
  });

  test('503 canal no disponible', () async {
    await falla<RegistroNoDisponible>(503, {
      'message': 'x',
      'codigo': 'canal_no_disponible',
    });
  });

  test('500 es desconocida', () async {
    await falla<RegistroDesconocido>(500, {'message': 'x'});
  });

  test('sin conexión', () async {
    red.servidor.sinRed = true;
    await expectLater(
      acceso.registrarConCelular(_datos),
      throwsA(isA<RegistroSinConexion>()),
    );
    expect(red.tokens.token, isNull);
  });

  test('los secretos no salen en toString', () {
    expect(_datos.toString(), isNot(contains('tok-ficticio')));
    expect(const RegistroTokenInvalido().toString(), isNot(contains('tok')));
  });
}
