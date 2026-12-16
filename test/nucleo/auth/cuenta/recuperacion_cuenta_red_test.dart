// «Recuperar tu cuenta» y la eliminación con Firebase contra un `ApiClient`
// falso: correo por código, celular por SMS de Firebase (ADR 0050) y los
// errores `en_uso` (ADR 0087 de `agroya-web`, paso 4).

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_red.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificador_sms.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _ApiFalso extends Mock implements ApiClient {}

class _TokenFalso extends Mock implements TokenStore {}

class _SmsFalso implements VerificadorSms {
  final enviados = <String>[];
  VerificacionCodigoFalla? fallaAlConfirmar;

  @override
  Future<EnvioSms> enviar(String telefono) async {
    enviados.add(telefono);
    return const EnvioSms(id: 'fb-1');
  }

  @override
  Future<String> idToken({required String id, required String codigo}) async {
    final f = fallaAlConfirmar;
    if (f != null) throw f;
    return 'id-token-$id-$codigo';
  }
}

Response<dynamic> _ok(Object? data, [int codigo = 200]) => Response<dynamic>(
  requestOptions: RequestOptions(path: '/x'),
  statusCode: codigo,
  data: data,
);

void main() {
  late _ApiFalso api;
  late _SmsFalso sms;
  late CuentaSeguridadRed repo;

  setUp(() {
    api = _ApiFalso();
    sms = _SmsFalso();
    repo = CuentaSeguridadRed(api: api, tokenStore: _TokenFalso(), sms: sms);
  });

  test('perfil lee telefono, correo y sus estados de UsuarioCampo', () async {
    when(() => api.get('/api/auth/sesion')).thenAnswer(
      (_) async => _ok({
        'usuario': {
          'telefono': '+59171234567',
          'telefono_verificado': true,
          'correo': 'luis@correo.com',
          'correo_verificado': false,
        },
      }),
    );
    final p = await repo.perfil();
    expect(p.telefono, '+59171234567');
    expect(p.telefonoVerificado, isTrue);
    expect(p.correo, 'luis@correo.com');
    expect(p.correoVerificado, isFalse);
  });

  group('correo', () {
    test('pide y confirma con el mismo correo', () async {
      when(() => api.post(any(), data: any(named: 'data'))).thenAnswer(
        (_) async => _ok({'message': 'x', 'destino': 'lu•••@correo.com'}, 202),
      );
      final enviado = await repo.pedirCodigoCorreo(' luis@correo.com ');
      expect(enviado.destino, 'lu•••@correo.com');
      verify(
        () => api.post(
          '/api/cuenta/correo/verificacion',
          data: {'correo': 'luis@correo.com'},
        ),
      ).called(1);
      await repo.confirmarCorreo(correo: 'luis@correo.com', codigo: '482913');
      verify(
        () => api.post(
          '/api/cuenta/correo/verificacion/confirmar',
          data: {'correo': 'luis@correo.com', 'codigo': '482913'},
        ),
      ).called(1);
    });

    test('409 correo_en_uso y correo_ya_verificado', () {
      expect(
        CuentaSeguridadRed.traducirFalla(
          const ApiExcepcionServidor(409, {'codigo': 'correo_en_uso'}),
        ),
        isA<CuentaContactoEnUso>().having(
          (f) => f.canal,
          'canal',
          CanalCodigo.correo,
        ),
      );
      expect(
        CuentaSeguridadRed.traducirFalla(
          const ApiExcepcionServidor(409, {'codigo': 'correo_ya_verificado'}),
        ),
        isA<CuentaCorreoYaVerificado>(),
      );
    });
  });

  group('celular con Firebase', () {
    test('envía el SMS y canjea el ID token en la API', () async {
      when(() => api.post(any(), data: any(named: 'data'))).thenAnswer(
        (_) async => _ok({
          'message': 'x',
          'telefono': '+59171234567',
          'telefono_verificado_en': '2026-12-16T12:00:00Z',
        }),
      );
      await repo.enviarSmsCelular('+59171234567');
      expect(sms.enviados, ['+59171234567']);
      await repo.confirmarCelular('123456');
      verify(
        () => api.post(
          '/api/cuenta/telefono/verificacion/firebase',
          data: {'firebase_id_token': 'id-token-fb-1-123456'},
        ),
      ).called(1);
    });

    test('código errado de Firebase es CuentaCodigoInvalido', () async {
      sms.fallaAlConfirmar = const VerificacionCodigoInvalido();
      await repo.enviarSmsCelular('+59171234567');
      expect(
        repo.confirmarCelular('000000'),
        throwsA(isA<CuentaCodigoInvalido>()),
      );
    });

    test('409 telefono_en_uso', () {
      expect(
        CuentaSeguridadRed.traducirFalla(
          const ApiExcepcionServidor(409, {'codigo': 'telefono_en_uso'}),
        ),
        isA<CuentaContactoEnUso>().having(
          (f) => f.canal,
          'canal',
          CanalCodigo.sms,
        ),
      );
    });

    test('sin Firebase el SMS no está disponible', () {
      final sinSms = CuentaSeguridadRed(api: api, tokenStore: _TokenFalso());
      expect(
        sinSms.enviarSmsCelular('+59171234567'),
        throwsA(isA<CuentaCanalNoDisponible>()),
      );
    });
  });

  group('eliminación', () {
    const eliminacion = {
      'eliminacion': {
        'estado': 'solicitada',
        'solicitada_en': '2026-12-16T12:00:00Z',
        'ejecutar_desde': '2026-12-23T12:00:00Z',
      },
    };

    test(
      'modo firebase: SMS al celular de la cuenta y firebase_id_token',
      () async {
        when(
          () => api.post(
            '/api/cuenta/eliminacion/codigo',
            data: any(named: 'data'),
          ),
        ).thenAnswer(
          (_) async => _ok({
            'modo': 'firebase',
            'message': 'x',
            'destino': '+591 ••••• 67',
          }, 202),
        );
        when(() => api.get('/api/auth/sesion')).thenAnswer(
          (_) async => _ok({
            'usuario': {
              'telefono': '+59171234567',
              'telefono_verificado': true,
            },
          }),
        );
        when(
          () => api.post('/api/cuenta/eliminacion', data: any(named: 'data')),
        ).thenAnswer((_) async => _ok(eliminacion, 202));

        final enviado = await repo.pedirCodigoEliminacion(CanalCodigo.sms);
        expect(enviado.destino, '+591 ••••• 67');
        expect(sms.enviados, ['+59171234567']);
        await repo.eliminarCuenta(codigo: '654321');
        verify(
          () => api.post(
            '/api/cuenta/eliminacion',
            data: {'firebase_id_token': 'id-token-fb-1-654321'},
          ),
        ).called(1);
      },
    );

    test('modo codigo: envía el codigo como hasta ahora', () async {
      when(
        () => api.post(
          '/api/cuenta/eliminacion/codigo',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => _ok({
          'modo': 'codigo',
          'message': 'x',
          'destino': 'lu•••@c.com',
        }, 202),
      );
      when(
        () => api.post('/api/cuenta/eliminacion', data: any(named: 'data')),
      ).thenAnswer((_) async => _ok(eliminacion, 202));

      await repo.pedirCodigoEliminacion(CanalCodigo.correo);
      await repo.eliminarCuenta(codigo: '482913');
      expect(sms.enviados, isEmpty);
      verify(
        () => api.post('/api/cuenta/eliminacion', data: {'codigo': '482913'}),
      ).called(1);
    });
  });
}
