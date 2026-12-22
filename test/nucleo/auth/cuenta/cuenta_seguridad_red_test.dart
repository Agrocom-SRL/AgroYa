// `CuentaSeguridadRed` contra un `ApiClient` falso: rutas, cuerpos, el
// contrato de errores de cuenta (422/429/503/409/403) y la renovación de la
// sesión.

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
  late _TokenFalso tokens;
  late CuentaSeguridadRed repo;
  final ahora = DateTime.utc(2026, 11, 27, 12);

  setUp(() {
    api = _ApiFalso();
    tokens = _TokenFalso();
    when(() => tokens.guardarToken(any())).thenAnswer((_) async {});
    repo = CuentaSeguridadRed(api: api, tokenStore: tokens, ahora: () => ahora);
  });

  group('fallas del servidor', () {
    test('503 canal_no_disponible es un fallo de canal, no de la persona', () {
      when(() => api.post(any(), data: any(named: 'data'))).thenThrow(
        const ApiExcepcionServidor(503, {
          'message': 'x',
          'codigo': 'canal_no_disponible',
          'canal': 'correo',
        }),
      );
      expect(
        repo.pedirCodigoEliminacion(CanalCodigo.correo),
        throwsA(
          isA<CuentaCanalNoDisponible>().having(
            (f) => f.canal,
            'canal',
            CanalCodigo.correo,
          ),
        ),
      );
    });

    test('429 trae la espera de Retry-After', () {
      when(() => api.post(any(), data: any(named: 'data'))).thenThrow(
        const ApiExcepcionServidor(
          429,
          null,
          reintentarEn: Duration(seconds: 90),
        ),
      );
      expect(
        repo.pedirCodigoEliminacion(CanalCodigo.correo),
        throwsA(
          isA<CuentaLimiteExcedido>().having(
            (f) => f.espera,
            'espera',
            const Duration(seconds: 90),
          ),
        ),
      );
    });

    test('422 codigo_invalido y 422 con errores por campo se distinguen', () {
      expect(
        CuentaSeguridadRed.traducirFalla(
          const ApiExcepcionServidor(422, {'codigo': 'codigo_invalido'}),
        ),
        isA<CuentaCodigoInvalido>(),
      );
      final datos = CuentaSeguridadRed.traducirFalla(
        const ApiExcepcionServidor(422, {
          'message': 'Datos inválidos',
          'errors': {
            'password_nueva': ['Mínimo 4 caracteres'],
          },
        }),
      );
      expect(datos, isA<CuentaDatosInvalidos>());
      expect(
        (datos as CuentaDatosInvalidos).porCampo['password_nueva'],
        'Mínimo 4 caracteres',
      );
    });

    test('sin red lanza CuentaSinConexion', () {
      when(
        () => api.post(any(), data: any(named: 'data')),
      ).thenThrow(const ApiExcepcionRed());
      expect(
        repo.pedirCodigoEliminacion(CanalCodigo.correo),
        throwsA(isA<CuentaSinConexion>()),
      );
    });
  });

  group('con sesión', () {
    test('perfil lee telefono_verificado y expira_en', () async {
      when(() => api.get(any())).thenAnswer(
        (_) async => _ok({
          'usuario': {'telefono_verificado': true, 'foto_url': '/f'},
          'dispositivo': {'expira_en': '2026-12-01T00:00:00Z'},
        }),
      );
      final p = await repo.perfil();
      expect(p.telefonoVerificado, isTrue);
      expect(p.fotoUrl, '/f');
      expect(p.expiraEn, DateTime.utc(2026, 12));
    });
  });

  group('renovar la sesión', () {
    void sesionQueExpira(String expira) =>
        when(() => api.get(any())).thenAnswer(
          (_) async => _ok({
            'usuario': {'telefono_verificado': true},
            'dispositivo': {'expira_en': expira},
          }),
        );

    test('con pocos días de vida pide un token nuevo y lo guarda', () async {
      sesionQueExpira('2026-11-30T00:00:00Z');
      when(() => api.post('/api/auth/renovar')).thenAnswer(
        (_) async => _ok({'token': '99|nuevo', 'token_type': 'Bearer'}, 201),
      );
      expect(await repo.renovarSiCorresponde(), isTrue);
      verify(() => tokens.guardarToken('99|nuevo')).called(1);
    });

    test('con mucha vida por delante no hace nada', () async {
      sesionQueExpira('2027-01-15T00:00:00Z');
      expect(await repo.renovarSiCorresponde(), isFalse);
      verifyNever(() => api.post('/api/auth/renovar'));
      verifyNever(() => tokens.guardarToken(any()));
    });

    test('un token que no caduca no se renueva', () async {
      when(() => api.get(any())).thenAnswer(
        (_) async => _ok({
          'usuario': {'telefono_verificado': true},
          'dispositivo': {'expira_en': null},
        }),
      );
      expect(await repo.renovarSiCorresponde(), isFalse);
    });

    test('sin red conserva el token guardado y no lanza', () async {
      sesionQueExpira('2026-11-30T00:00:00Z');
      when(
        () => api.post('/api/auth/renovar'),
      ).thenThrow(const ApiExcepcionRed());
      expect(await repo.renovarSiCorresponde(), isFalse);
      verifyNever(() => tokens.guardarToken(any()));
    });

    test('401 al renovar no lanza (el cliente HTTP ya volvió al ingreso)', () {
      sesionQueExpira('2026-11-30T00:00:00Z');
      when(
        () => api.post('/api/auth/renovar'),
      ).thenThrow(const ApiExcepcionServidor(401, null));
      expect(repo.renovarSiCorresponde(), completion(isFalse));
    });
  });

  group('eliminar la cuenta', () {
    test('consulta: estado y pendientes con su acción', () async {
      when(() => api.get('/api/cuenta/eliminacion')).thenAnswer(
        (_) async => _ok({
          'eliminacion': null,
          'pendientes': [
            {'motivo': 'servicio_en_curso', 'accion': 'dar_de_baja_trabajos'},
            {'motivo': 'desconocido', 'accion': 'esperar_reclamo'},
            {'motivo': 'reclamo_propio_abierto', 'accion': 'retirar_reclamo'},
            {'motivo': 'operadores_vinculados', 'accion': 'nueva_accion'},
          ],
        }),
      );
      final c = await repo.consultarEliminacion();
      expect(c.eliminacion, isNull);
      expect(c.bloqueada, isTrue);
      expect(c.pendientes, const [
        PendienteEliminacion(
          motivo: MotivoPendiente.servicioEnCurso,
          accion: AccionPendiente.darDeBajaTrabajos,
        ),
        PendienteEliminacion(
          motivo: MotivoPendiente.reclamoPropioAbierto,
          accion: AccionPendiente.retirarReclamo,
        ),
        PendienteEliminacion(
          motivo: MotivoPendiente.operadoresVinculados,
          accion: null,
        ),
      ]);
    });

    test('vista previa de la baja masiva', () async {
      when(() => api.get('/api/cuenta/trabajos-en-curso/baja')).thenAnswer(
        (_) async =>
            _ok({'trabajos': 2, 'puntos': 3, 'peso': 2, 'detalle': <Object>[]}),
      );
      final v = await repo.vistaPreviaBajaTrabajos();
      expect((v.trabajos, v.puntos, v.peso), (2, 3, 2));
    });

    test('la baja masiva envía el motivo común y devuelve los ids', () async {
      when(() => api.post(any(), data: any(named: 'data'))).thenAnswer(
        (_) async => _ok({
          'dados_de_baja': [101, 102],
        }),
      );
      final ids = await repo.darDeBajaTrabajos(
        motivo: ' Dejo de operar en la plataforma. ',
      );
      expect(ids, [101, 102]);
      verify(
        () => api.post(
          '/api/cuenta/trabajos-en-curso/baja',
          data: {'motivo': 'Dejo de operar en la plataforma.'},
        ),
      ).called(1);
    });

    test('la baja masiva con motivo corto es un 422 por campo', () {
      when(() => api.post(any(), data: any(named: 'data'))).thenThrow(
        const ApiExcepcionServidor(422, {
          'message': 'El motivo es obligatorio.',
          'errors': {
            'motivo': ['El motivo es obligatorio.'],
          },
        }),
      );
      expect(
        repo.darDeBajaTrabajos(motivo: 'corto'),
        throwsA(isA<CuentaDatosInvalidos>()),
      );
    });

    test('envía solo el codigo, nunca password (ADR 0045)', () async {
      when(() => api.post(any(), data: any(named: 'data'))).thenAnswer(
        (_) async => _ok({
          'eliminacion': {
            'estado': 'solicitada',
            'solicitada_en': '2026-11-27T12:00:00Z',
            'ejecutar_desde': '2026-12-04T12:00:00Z',
            'cancelada_en': null,
            'motivo_posposicion': null,
          },
        }, 202),
      );
      final e = await repo.eliminarCuenta(codigo: ' 123456 ');
      expect(e.estado, EstadoEliminacion.solicitada);
      expect(e.ejecutarDesde, DateTime.utc(2026, 12, 4, 12));
      verify(
        () => api.post('/api/cuenta/eliminacion', data: {'codigo': '123456'}),
      ).called(1);
    });

    test('409 eliminacion_bloqueada trae los pendientes', () {
      when(() => api.post(any(), data: any(named: 'data'))).thenThrow(
        const ApiExcepcionServidor(409, {
          'codigo': 'eliminacion_bloqueada',
          'pendientes': [
            {
              'motivo': 'operadores_vinculados',
              'accion': 'pedir_cambio_de_encargado',
            },
          ],
        }),
      );
      expect(
        repo.eliminarCuenta(codigo: '123456'),
        throwsA(
          isA<CuentaEliminacionBloqueada>()
              .having((f) => f.pendientes, 'pendientes', const [
                PendienteEliminacion(
                  motivo: MotivoPendiente.operadoresVinculados,
                  accion: AccionPendiente.pedirCambioDeEncargado,
                ),
              ]),
        ),
      );
    });

    test('422 codigo_invalido al eliminar', () {
      when(() => api.post(any(), data: any(named: 'data'))).thenThrow(
        const ApiExcepcionServidor(422, {'codigo': 'codigo_invalido'}),
      );
      expect(
        repo.eliminarCuenta(codigo: '111111'),
        throwsA(isA<CuentaCodigoInvalido>()),
      );
    });

    test('403 cuenta_en_eliminacion', () {
      expect(
        CuentaSeguridadRed.traducirFalla(
          const ApiExcepcionServidor(403, {'codigo': 'cuenta_en_eliminacion'}),
        ),
        isA<CuentaEnEliminacion>(),
      );
    });

    test('conservar la cuenta llama a cancelar', () async {
      when(() => api.post('/api/cuenta/eliminacion/cancelar')).thenAnswer(
        (_) async => _ok({
          'eliminacion': {
            'estado': 'cancelada',
            'solicitada_en': '2026-11-27T12:00:00Z',
            'ejecutar_desde': '2026-12-04T12:00:00Z',
          },
        }),
      );
      final e = await repo.conservarCuenta();
      expect(e.estado, EstadoEliminacion.cancelada);
      expect(e.vigente, isFalse);
    });
  });

  group('dominio', () {
    test('días restantes de la gracia', () {
      final e = EliminacionCuenta(
        estado: EstadoEliminacion.solicitada,
        solicitadaEn: DateTime.utc(2026, 11, 27),
        ejecutarDesde: DateTime.utc(2026, 12, 4),
      );
      expect(e.diasRestantes(DateTime.utc(2026, 11, 27)), 7);
      expect(e.diasRestantes(DateTime.utc(2026, 12, 3, 12)), 1);
      expect(e.diasRestantes(DateTime.utc(2026, 12, 9)), 0);
    });
  });

  test('422 sin_destino lleva el canal de la ruta que lo pidió', () {
    expect(
      CuentaSeguridadRed.traducirFalla(
        const ApiExcepcionServidor(422, {'codigo': 'sin_destino'}),
        canal: CanalCodigo.correo,
      ),
      isA<CuentaSinDestino>().having(
        (f) => f.canal,
        'canal',
        CanalCodigo.correo,
      ),
    );
  });
}
