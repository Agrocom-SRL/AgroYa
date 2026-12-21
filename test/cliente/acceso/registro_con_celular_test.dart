// Capa de datos del registro del cliente con celular (T11, ADR 0045):
// `POST /api/clientes/registro-por-celular` con fixtures de
// `test/fixtures/api_cliente/`.

import 'dart:convert';
import 'dart:io';

import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/data/acceso_red.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';
import 'package:agroya/nucleo/auth/acceso/data/acceso_demo.dart';
import 'package:agroya/nucleo/auth/acceso/data/onboarding_store.dart';

const _ruta = '/api/clientes/registro-por-celular';

Map<String, dynamic> _fx(String nombre) =>
    jsonDecode(
          File('test/fixtures/api_cliente/$nombre.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

Object? _cuerpoDe(String nombre) => (_fx(nombre)['respuesta'] as Map)['cuerpo'];

class _Onboarding implements OnboardingStore {
  @override
  Future<bool> visto() async => true;

  @override
  Future<void> marcar() async {}
}

class _TokenQueFalla extends TokenEnMemoria {
  @override
  Future<void> guardarToken(String nuevo) async =>
      throw StateError('almacén caído');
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
  group('red', () {
    late EntornoRed red;
    late AccesoRedCliente acceso;

    setUp(() {
      red = EntornoRed(token: null);
      acceso = AccesoRedCliente(
        api: red.api,
        tokenStore: red.tokens,
        dispositivoStore: DispositivoFijo(),
        onboarding: _Onboarding(),
      );
    });

    void sesion() {
      red.servidor.responder(
        'GET',
        '/api/auth/sesion',
        cuerpo: {
          'usuario': {'name': 'Rosa Ejemplo', 'username': null},
        },
      );
      red.servidor.responder(
        'GET',
        '/api/clientes/mi',
        cuerpo: {
          'cliente': {'tipo': 'persona', 'telefono': '+591 70000000'},
        },
      );
    }

    test('envía el cuerpo exacto y abre la sesión', () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: 201,
        cuerpo: _cuerpoDe('clientes-registro-celular'),
      );
      sesion();
      final r = await acceso.registrarConCelular(_datos);

      final p = red.servidor.de('POST', _ruta).single;
      expect(p.cuerpo, {
        'token_de_verificacion': 'tok-ficticio-0001',
        'nombre': 'Rosa',
        'apellido': 'Ejemplo',
        'mayor_de_edad': true,
        'acepta_terminos_version': '2026-2',
        'acepta_privacidad_version': '2026-2',
        'uuid_dispositivo': '11111111-1111-4111-8111-111111111111',
        'nombre_dispositivo': 'AgroYa cliente',
      });
      expect(r.sesion.nombre, 'Rosa Ejemplo');
      expect(r.sesion.usuario, '');
      expect(r.sesion.telefono, '+591 70000000');
      expect(r.siguiente, [
        PasoPendienteRegistro.documento,
        PasoPendienteRegistro.correo,
      ]);
      // El token de sesión vive solo en el almacén seguro.
      expect(red.tokens.token, '1|ficticio-sesion');
    });

    test('envía el otro contacto opcional del registro (ADR 0087)', () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: 201,
        cuerpo: _cuerpoDe('clientes-registro-celular'),
      );
      sesion();
      await acceso.registrarConCelular(
        const DatosRegistroConCelular(
          token: TokenDeVerificacion('tok-ficticio-0001'),
          nombre: 'Rosa',
          apellido: 'Ejemplo',
          aceptacion: AceptacionLegal(
            terminosVersion: '2026-2',
            privacidadVersion: '2026-2',
          ),
          telefono: '+59171234567',
        ),
      );

      final cuerpo = red.servidor.de('POST', _ruta).single.cuerpo as Map;
      expect(cuerpo['telefono'], '+59171234567');
      expect(cuerpo.containsKey('correo'), isFalse);
    });

    test('un texto nuevo de `falta` queda como desconocido', () async {
      final cuerpo = Map<String, dynamic>.from(
        _cuerpoDe('clientes-registro-celular')! as Map,
      )..['falta'] = ['documento', 'huella'];
      red.servidor.responder('POST', _ruta, codigo: 201, cuerpo: cuerpo);
      sesion();
      final r = await acceso.registrarConCelular(_datos);
      expect(r.siguiente, [
        PasoPendienteRegistro.documento,
        PasoPendienteRegistro.desconocido,
      ]);
    });

    test('si falla leer la sesión, usa el 201 y conserva el token', () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: 201,
        cuerpo: _cuerpoDe('clientes-registro-celular'),
      );
      final r = await acceso.registrarConCelular(_datos);
      expect(r.sesion.nombre, 'Rosa Ejemplo');
      expect(red.tokens.token, '1|ficticio-sesion');
    });

    test(
      '201 sin token o con token vacío es desconocida y no guarda',
      () async {
        for (final t in [null, '']) {
          final cuerpo = Map<String, dynamic>.from(
            _cuerpoDe('clientes-registro-celular')! as Map,
          )..['token'] = t;
          red.servidor.responder('POST', _ruta, codigo: 201, cuerpo: cuerpo);
          sesion();
          await expectLater(
            acceso.registrarConCelular(_datos),
            throwsA(isA<RegistroDesconocido>()),
          );
          expect(red.tokens.token, isNull);
        }
      },
    );

    test('un fallo del almacenamiento sale como falla tipada', () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: 201,
        cuerpo: _cuerpoDe('clientes-registro-celular'),
      );
      final a = AccesoRedCliente(
        api: red.api,
        tokenStore: _TokenQueFalla(),
        dispositivoStore: DispositivoFijo(),
        onboarding: _Onboarding(),
      );
      await expectLater(
        a.registrarConCelular(_datos),
        throwsA(isA<RegistroDesconocido>()),
      );
    });

    test('401 al leer la sesión borra el token y falla', () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: 201,
        cuerpo: _cuerpoDe('clientes-registro-celular'),
      );
      red.servidor.responder(
        'GET',
        '/api/auth/sesion',
        codigo: 401,
        cuerpo: {'message': 'x'},
      );
      await expectLater(
        acceso.registrarConCelular(_datos),
        throwsA(isA<RegistroDesconocido>()),
      );
      expect(red.tokens.token, isNull);
    });

    test(
      'sin conexión al leer la sesión usa el 201 y conserva el token',
      () async {
        red.servidor.responder(
          'POST',
          _ruta,
          codigo: 201,
          cuerpo: _cuerpoDe('clientes-registro-celular'),
        );
        red.servidor.responder('GET', '/api/auth/sesion', codigo: 503);
        final r = await acceso.registrarConCelular(_datos);
        expect(r.sesion.nombre, 'Rosa Ejemplo');
        expect(red.tokens.token, '1|ficticio-sesion');
      },
    );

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
        _cuerpoDe('clientes-registro-celular-ya-registrada'),
      );
    });

    test('422 token inválido', () async {
      await falla<RegistroTokenInvalido>(
        422,
        _cuerpoDe('clientes-registro-celular-token-invalido'),
      );
    });

    test('422 versión legal desactualizada trae las vigentes', () async {
      await falla<RegistroVersionLegalDesactualizada>(
        422,
        _cuerpoDe('clientes-registro-celular-version-legal'),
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

    test('429 trae la espera', () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: 429,
        cuerpo: {'message': 'x'},
      );
      await expectLater(
        acceso.registrarConCelular(_datos),
        throwsA(isA<RegistroDemasiadosIntentos>()),
      );
    });

    test('503 canal no disponible', () async {
      await falla<RegistroNoDisponible>(503, {
        'message': 'x',
        'codigo': 'canal_no_disponible',
      });
    });

    test('sin conexión', () async {
      red.servidor.sinRed = true;
      await expectLater(
        acceso.registrarConCelular(_datos),
        throwsA(isA<RegistroSinConexion>()),
      );
    });

    test('500 es desconocida', () async {
      await falla<RegistroDesconocido>(500, {'message': 'x'});
    });

    test('los secretos no salen en toString', () {
      expect(_datos.toString(), isNot(contains('tok-ficticio')));
      expect(const RegistroTokenInvalido().toString(), isNot(contains('tok')));
    });
  });

  group('demo', () {
    late AlmacenDemoCliente almacen;
    late AccesoDemoCliente demo;

    setUp(() {
      almacen = AlmacenDemoCliente();
      demo = AccesoDemoCliente(almacen, latencia: Duration.zero);
    });

    DatosRegistroConCelular con(String t) => DatosRegistroConCelular(
      token: TokenDeVerificacion(t),
      nombre: 'Rosa',
      apellido: 'Ejemplo',
      aceptacion: _datos.aceptacion,
    );

    test('cualquier token crea la cuenta', () async {
      final r = await demo.registrarConCelular(con('cualquiera'));
      expect(r.sesion.nombre, 'Rosa Ejemplo');
      expect(r.siguiente, contains(PasoPendienteRegistro.documento));
      expect(await demo.sesionActual(), r.sesion);
    });

    test('el valor reservado simula «ya tienes una cuenta»', () async {
      await expectLater(
        demo.registrarConCelular(con(AccesoDemo.tokenCuentaExistenteDemo)),
        throwsA(isA<RegistroCuentaYaRegistrada>()),
      );
    });

    test('el valor reservado simula token inválido', () async {
      await expectLater(
        demo.registrarConCelular(con(AccesoDemo.tokenInvalidoDemo)),
        throwsA(isA<RegistroTokenInvalido>()),
      );
    });
  });
}
