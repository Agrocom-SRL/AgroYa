// «Recuperar tu cuenta» y la eliminación contra un `ApiClient` falso: el
// correo por código y los errores `en_uso` (ADR 0087 de `agroya-web`,
// paso 4). Solo correo: el SMS se retiró (ADR 0089 de `agroya-web`).

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_red.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _ApiFalso extends Mock implements ApiClient {}

class _TokenFalso extends Mock implements TokenStore {}

Response<dynamic> _ok(Object? data, [int codigo = 200]) => Response<dynamic>(
  requestOptions: RequestOptions(path: '/x'),
  statusCode: codigo,
  data: data,
);

void main() {
  late _ApiFalso api;
  late CuentaSeguridadRed repo;

  setUp(() {
    api = _ApiFalso();
    repo = CuentaSeguridadRed(api: api, tokenStore: _TokenFalso());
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

  group('eliminación', () {
    const eliminacion = {
      'eliminacion': {
        'estado': 'solicitada',
        'solicitada_en': '2026-12-16T12:00:00Z',
        'ejecutar_desde': '2026-12-23T12:00:00Z',
      },
    };

    test('envía el codigo del correo', () async {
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
      verify(
        () => api.post('/api/cuenta/eliminacion', data: {'codigo': '482913'}),
      ).called(1);
    });
  });
}
