// `VerificacionCodigoRed` contra un `ApiClient` falso: ruta, método y cuerpo
// de cada llamada, el mapeo de errores y las respuestas malformadas.
// Los ejemplos salen de `test/fixtures/api_nucleo/`.

import 'dart:convert';
import 'dart:io';

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_red.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificador_sms_falso.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificador_sms.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _ApiFalso extends Mock implements ApiClient {}

/// Doble de Firebase Phone Auth: anota lo que se le pide.
class _SmsFalso implements VerificadorSms {
  _SmsFalso({this.falla, this.automatico, this.instantaneo});

  final VerificacionCodigoFalla? falla;
  final Stream<String>? automatico;
  final Stream<String>? instantaneo;
  final enviados = <String>[];
  final confirmados = <(String, String)>[];

  @override
  Future<EnvioSms> enviar(String telefono) async {
    enviados.add(telefono);
    return EnvioSms(
      id: 'fb-1',
      codigoAutomatico: automatico,
      idTokenAutomatico: instantaneo,
    );
  }

  @override
  Future<String> idToken({required String id, required String codigo}) async {
    confirmados.add((id, codigo));
    if (falla != null) throw falla!;
    return 'idTokenFicticioDeFirebase';
  }
}

Map<String, dynamic> _ejemplo(String nombre) =>
    jsonDecode(
          File(
            'test/fixtures/api_nucleo/verificacion-celular-$nombre.json',
          ).readAsStringSync(),
        )
        as Map<String, dynamic>;

Map<String, dynamic> _respuesta(String n) =>
    _ejemplo(n)['respuesta'] as Map<String, dynamic>;

Response<dynamic> _ok(Object? data, [int codigo = 200]) => Response<dynamic>(
  requestOptions: RequestOptions(path: '/x'),
  statusCode: codigo,
  data: data,
);

/// El error que lanzaría `ApiClient` con la respuesta del ejemplo.
ApiExcepcionServidor _error(String nombre, {bool conCabecera = true}) {
  final r = _respuesta(nombre);
  final cab = r['cabeceras'] as Map?;
  final seg = conCabecera ? int.tryParse('${cab?['Retry-After']}') : null;
  return ApiExcepcionServidor(
    r['estado'] as int,
    r['cuerpo'],
    reintentarEn: seg == null ? null : Duration(seconds: seg),
  );
}

void main() {
  late _ApiFalso api;
  late VerificacionCodigoRed repo;

  setUp(() {
    api = _ApiFalso();
    repo = VerificacionCodigoRed(api: api);
  });

  void respondeIniciar(Object? cuerpo, [int estado = 202]) => when(
    () =>
        api.post('/api/verificacion-celular/iniciar', data: any(named: 'data')),
  ).thenAnswer((_) async => _ok(cuerpo, estado));

  void fallaIniciar(Object error) => when(
    () =>
        api.post('/api/verificacion-celular/iniciar', data: any(named: 'data')),
  ).thenThrow(error);

  void fallaConfirmar(Object error) => when(
    () => api.post(
      '/api/verificacion-celular/confirmar',
      data: any(named: 'data'),
    ),
  ).thenThrow(error);

  group('iniciar', () {
    test('envía teléfono y app del cliente y lee las fechas', () async {
      respondeIniciar(_respuesta('iniciar')['cuerpo']);
      final r = await repo.iniciar(
        telefono: ' +591 70012345 ',
        app: AppCuenta.cliente,
      );
      verify(
        () => api.post(
          '/api/verificacion-celular/iniciar',
          data: {'telefono': '+591 70012345', 'app': 'cliente'},
        ),
      ).called(1);
      expect(r.verificacionId, '9d1c2b7e-4a55-4f0e-8a31-5b6c7d8e9f01');
      expect(r.expiraEn!.toUtc(), DateTime.utc(2026, 12, 14, 15, 10));
      expect(r.reenviarEn.toUtc(), DateTime.utc(2026, 12, 14, 15, 0, 30));
    });

    test('un correo viaja como `correo`, sin `telefono` (ADR 0049)', () async {
      final ejemplo = _ejemplo('iniciar-correo');
      respondeIniciar(_respuesta('iniciar-correo')['cuerpo']);
      final r = await repo.iniciar(
        telefono: ' ana@example.com ',
        app: AppCuenta.cliente,
      );
      verify(
        () => api.post(
          '/api/verificacion-celular/iniciar',
          data: (ejemplo['peticion'] as Map)['cuerpo'],
        ),
      ).called(1);
      expect(r.verificacionId, '9d1c2b7e-4a55-4f0e-8a31-5b6c7d8e9f02');
    });

    test(
      '`modo: firebase` sin verificador de SMS es canal no disponible',
      () async {
        respondeIniciar(_respuesta('iniciar-firebase')['cuerpo']);
        await expectLater(
          repo.iniciar(telefono: '+591 70012345', app: AppCuenta.cliente),
          throwsA(isA<VerificacionCanalNoDisponible>()),
        );
      },
    );

    test('el operador envía `proveedor`, nunca `operador`', () async {
      respondeIniciar(_respuesta('iniciar')['cuerpo']);
      await repo.iniciar(telefono: '70012345', app: AppCuenta.proveedor);
      verify(
        () => api.post(
          '/api/verificacion-celular/iniciar',
          data: {'telefono': '70012345', 'app': 'proveedor'},
        ),
      ).called(1);
    });

    test('la petición del ejemplo coincide con la ruta y el método', () {
      final p = _ejemplo('iniciar')['peticion'] as Map;
      expect(p['metodo'], 'POST');
      expect(p['ruta'], '/api/verificacion-celular/iniciar');
      expect(p['autenticada'], false);
    });

    for (final (nombre, cuerpo) in <(String, Object?)>[
      (
        'sin id',
        {
          'expira_en': '2026-12-14T15:10:00Z',
          'reenviar_en': '2026-12-14T15:00:30Z',
        },
      ),
      (
        'sin expira_en',
        {'verificacion_id': 'a', 'reenviar_en': '2026-12-14T15:00:30Z'},
      ),
      (
        'reenviar_en ilegible',
        {
          'verificacion_id': 'a',
          'expira_en': '2026-12-14T15:10:00Z',
          'reenviar_en': 'mañana',
        },
      ),
      ('cuerpo que no es objeto', 'hola'),
      ('cuerpo nulo', null),
    ]) {
      test('respuesta malformada ($nombre): error desconocido', () {
        respondeIniciar(cuerpo);
        expect(
          repo.iniciar(telefono: '1', app: AppCuenta.cliente),
          throwsA(isA<VerificacionErrorDesconocido>()),
        );
      });
    }
  });

  group('confirmar', () {
    test('envía id y código y devuelve el token', () async {
      when(
        () => api.post(
          '/api/verificacion-celular/confirmar',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => _ok(_respuesta('confirmar')['cuerpo']));
      final t = await repo.confirmar(verificacionId: 'v-1', codigo: ' 123456 ');
      verify(
        () => api.post(
          '/api/verificacion-celular/confirmar',
          data: {'verificacion_id': 'v-1', 'codigo': '123456'},
        ),
      ).called(1);
      expect(
        t,
        const TokenDeVerificacion(
          'tokenFicticioDeVerificacion0000000000000000',
        ),
      );
    });

    test('sin token en la respuesta: error desconocido', () {
      when(
        () => api.post(
          '/api/verificacion-celular/confirmar',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => _ok({'token_vence_en': 'x'}));
      expect(
        repo.confirmar(verificacionId: 'v', codigo: '123456'),
        throwsA(isA<VerificacionErrorDesconocido>()),
      );
    });

    test('422 codigo_invalido', () {
      fallaConfirmar(_error('codigo-invalido'));
      expect(
        repo.confirmar(verificacionId: 'v', codigo: '000000'),
        throwsA(isA<VerificacionCodigoInvalido>()),
      );
    });

    test('un 422 de validación es error desconocido', () {
      fallaConfirmar(
        const ApiExcepcionServidor(422, {
          'message': 'x',
          'errors': {
            'codigo': ['x'],
          },
        }),
      );
      expect(
        repo.confirmar(verificacionId: 'v', codigo: '1'),
        throwsA(isA<VerificacionErrorDesconocido>()),
      );
    });

    test('ni el token ni el código salen en toString', () {
      const t = TokenDeVerificacion('secreto');
      expect(t.toString(), isNot(contains('secreto')));
    });
  });

  group('reenviar', () {
    test('vuelve a llamar a iniciar con el mismo teléfono y app', () async {
      respondeIniciar(_respuesta('iniciar')['cuerpo']);
      await repo.reenviar(
        verificacionId: 'viejo',
        telefono: '70012345',
        app: AppCuenta.proveedor,
      );
      verify(
        () => api.post(
          '/api/verificacion-celular/iniciar',
          data: {'telefono': '70012345', 'app': 'proveedor'},
        ),
      ).called(1);
      verifyNever(
        () => api.post(
          '/api/verificacion-celular/confirmar',
          data: any(named: 'data'),
        ),
      );
    });
  });

  group('errores', () {
    test('429 usa Retry-After', () async {
      fallaIniciar(_error('demasiadas'));
      await expectLater(
        repo.iniciar(telefono: '1', app: AppCuenta.cliente),
        throwsA(
          isA<VerificacionDemasiadosIntentos>().having(
            (e) => e.espera,
            'espera',
            const Duration(seconds: 30),
          ),
        ),
      );
    });

    test('429 sin Retry-After usa la espera por defecto', () async {
      fallaIniciar(_error('demasiadas', conCabecera: false));
      await expectLater(
        repo.iniciar(telefono: '1', app: AppCuenta.cliente),
        throwsA(
          isA<VerificacionDemasiadosIntentos>().having(
            (e) => e.espera,
            'espera',
            VerificacionCodigoRed.esperaPorDefecto,
          ),
        ),
      );
    });

    test('429 genérico del limitador, sin cuerpo, también espera', () {
      fallaConfirmar(
        const ApiExcepcionServidor(
          429,
          null,
          reintentarEn: Duration(seconds: 60),
        ),
      );
      expect(
        repo.confirmar(verificacionId: 'v', codigo: '1'),
        throwsA(
          isA<VerificacionDemasiadosIntentos>().having(
            (e) => e.espera,
            'espera',
            const Duration(seconds: 60),
          ),
        ),
      );
    });

    test('503 canal_no_disponible', () {
      fallaIniciar(_error('canal-no-disponible'));
      expect(
        repo.iniciar(telefono: '1', app: AppCuenta.cliente),
        throwsA(isA<VerificacionCanalNoDisponible>()),
      );
    });

    test('sin red o tiempo agotado: sin conexión', () {
      fallaIniciar(const ApiExcepcionRed());
      expect(
        repo.iniciar(telefono: '1', app: AppCuenta.cliente),
        throwsA(isA<VerificacionSinConexion>()),
      );
      fallaConfirmar(const ApiExcepcionRed());
      expect(
        repo.confirmar(verificacionId: 'v', codigo: '1'),
        throwsA(isA<VerificacionSinConexion>()),
      );
    });

    test('500 y error desconocido: error desconocido', () {
      fallaIniciar(const ApiExcepcionServidor(500, null));
      expect(
        repo.iniciar(telefono: '1', app: AppCuenta.cliente),
        throwsA(isA<VerificacionErrorDesconocido>()),
      );
      fallaConfirmar(const ApiExcepcionDesconocida('x'));
      expect(
        repo.confirmar(verificacionId: 'v', codigo: '1'),
        throwsA(isA<VerificacionErrorDesconocido>()),
      );
    });
  });

  group('modo firebase (ADR 0050)', () {
    final reloj = DateTime.utc(2026, 12, 16, 10);

    VerificacionCodigoRed conSms(VerificadorSms sms) =>
        VerificacionCodigoRed(api: api, sms: sms, ahora: () => reloj);

    void respondeFirebase(Object? cuerpo) => when(
      () => api.post(
        '/api/verificacion-celular/firebase',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => _ok(cuerpo));

    test('envía el SMS con Firebase y canjea el ID token', () async {
      final sms = _SmsFalso();
      final repo = conSms(sms);
      respondeIniciar(_respuesta('iniciar-firebase')['cuerpo']);
      respondeFirebase(_respuesta('firebase')['cuerpo']);

      final r = await repo.iniciar(
        telefono: '+59170012345',
        app: AppCuenta.proveedor,
      );
      expect(sms.enviados, ['+59170012345']);
      expect(r.expiraEn, isNull);
      expect(r.reenviarEn, reloj.add(VerificacionCodigoRed.esperaReenvioSms));

      final token = await repo.confirmar(
        verificacionId: r.verificacionId,
        codigo: '123456',
      );
      expect(sms.confirmados.single, ('fb-1', '123456'));
      verify(
        () => api.post(
          '/api/verificacion-celular/firebase',
          data: {
            'firebase_id_token': 'idTokenFicticioDeFirebase',
            'app': 'proveedor',
          },
        ),
      ).called(1);
      verifyNever(
        () => api.post(
          '/api/verificacion-celular/confirmar',
          data: any(named: 'data'),
        ),
      );
      expect(
        token,
        const TokenDeVerificacion(
          'tokenFicticioDeVerificacion0000000000000000',
        ),
      );
    });

    test('el código que Firebase rechaza es código inválido', () async {
      final repo = conSms(_SmsFalso(falla: const VerificacionCodigoInvalido()));
      respondeIniciar(_respuesta('iniciar-firebase')['cuerpo']);
      final r = await repo.iniciar(
        telefono: '+59170012345',
        app: AppCuenta.cliente,
      );
      await expectLater(
        repo.confirmar(verificacionId: r.verificacionId, codigo: '000000'),
        throwsA(isA<VerificacionCodigoInvalido>()),
      );
    });

    test('`422 firebase_token_invalido` se reintenta', () async {
      final repo = conSms(_SmsFalso());
      respondeIniciar(_respuesta('iniciar-firebase')['cuerpo']);
      when(
        () => api.post(
          '/api/verificacion-celular/firebase',
          data: any(named: 'data'),
        ),
      ).thenThrow(_error('firebase-token-invalido'));
      final r = await repo.iniciar(
        telefono: '+59170012345',
        app: AppCuenta.cliente,
      );
      await expectLater(
        repo.confirmar(verificacionId: r.verificacionId, codigo: '123456'),
        throwsA(isA<VerificacionErrorDesconocido>()),
      );
    });

    test('el código leído por Android llega a la pantalla', () async {
      final repo = conSms(_SmsFalso(automatico: Stream.value('654321')));
      respondeIniciar(_respuesta('iniciar-firebase')['cuerpo']);
      final r = await repo.iniciar(
        telefono: '+59170012345',
        app: AppCuenta.cliente,
      );
      expect(await r.codigoAutomatico!.first, '654321');
    });

    test('la verificación instantánea canjea el ID token sin código', () async {
      final sms = _SmsFalso(
        instantaneo: Stream.value('idTokenInstantaneoDeFirebase'),
      );
      final repo = conSms(sms);
      respondeIniciar(_respuesta('iniciar-firebase')['cuerpo']);
      respondeFirebase(_respuesta('firebase')['cuerpo']);
      final r = await repo.iniciar(
        telefono: '+59170012345',
        app: AppCuenta.proveedor,
      );
      final token = await r.verificadoAutomatico!.first;
      expect(sms.confirmados, isEmpty);
      verify(
        () => api.post(
          '/api/verificacion-celular/firebase',
          data: {
            'firebase_id_token': 'idTokenInstantaneoDeFirebase',
            'app': 'proveedor',
          },
        ),
      ).called(1);
      expect(
        token,
        const TokenDeVerificacion(
          'tokenFicticioDeVerificacion0000000000000000',
        ),
      );
    });

    test('la verificación instantánea traduce el rechazo de la API', () async {
      final repo = conSms(_SmsFalso(instantaneo: Stream.value('idToken')));
      respondeIniciar(_respuesta('iniciar-firebase')['cuerpo']);
      when(
        () => api.post(
          '/api/verificacion-celular/firebase',
          data: any(named: 'data'),
        ),
      ).thenThrow(_error('firebase-token-invalido'));
      final r = await repo.iniciar(
        telefono: '+59170012345',
        app: AppCuenta.cliente,
      );
      await expectLater(
        r.verificadoAutomatico!.first,
        throwsA(isA<VerificacionErrorDesconocido>()),
      );
    });

    test('el modo falso canjea `prueba:<telefono>`', () async {
      final repo = conSms(const VerificadorSmsFalso());
      respondeIniciar(_respuesta('iniciar-firebase')['cuerpo']);
      respondeFirebase(_respuesta('firebase')['cuerpo']);
      final r = await repo.iniciar(
        telefono: '+59170012345',
        app: AppCuenta.cliente,
      );
      await repo.confirmar(verificacionId: r.verificacionId, codigo: '111111');
      verify(
        () => api.post(
          '/api/verificacion-celular/firebase',
          data: {'firebase_id_token': 'prueba:+59170012345', 'app': 'cliente'},
        ),
      ).called(1);
    });
  });
}
