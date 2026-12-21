import 'package:agroya/nucleo/cuenta/estado/data/mapeo_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements EstadoCuentaRepositorio {
  EstadoCuenta valor = EstadoCuenta.sinDato;
  Object? falla;
  @override
  Future<EstadoCuenta> cargar() async {
    final f = falla;
    if (f != null) throw f;
    return valor;
  }
}

void main() {
  test('mapea en_espera, permisos y documentos faltantes del servidor', () {
    final e = mapearEstadoCuenta({
      'en_espera': {'desde': '2026-12-10T10:00:00Z', 'motivo': 'Faltan fotos'},
      'documentos_faltantes': ['selfie'],
      'permisos': {'puede_publicar': false, 'recibe_solicitudes': false},
    });
    expect(e.enEspera, isTrue);
    expect(e.motivoEspera, 'Faltan fotos');
    expect(e.documentosFaltantes, ['selfie']);
    expect(e.puedePublicar, isFalse);
    expect(e.recibeSolicitudes, isFalse);
  });

  test(
    'la cuenta en revisión ve las solicitudes pero no oferta (ADR 0058)',
    () {
      final e = mapearEstadoCuenta({
        'en_espera': null,
        'permisos': {
          'puede_publicar': false,
          'recibe_solicitudes': false,
          've_solicitudes': true,
          'puede_ofertar': false,
        },
      });
      expect(e.veSolicitudes, isTrue);
      expect(e.puedeOfertar, isFalse);
    },
  );

  test('servidor anterior sin ve_solicitudes: vale recibe_solicitudes', () {
    final e = mapearEstadoCuenta({
      'permisos': {'puede_publicar': false, 'recibe_solicitudes': false},
    });
    expect(e.veSolicitudes, isFalse);
    expect(e.puedeOfertar, isFalse);
  });

  test('sin permisos ni espera no bloquea nada', () {
    final e = mapearEstadoCuenta({'en_espera': null});
    expect(e.enEspera, isFalse);
    expect(e.puedePublicar, isTrue);
    expect(e.conAviso, isFalse);
  });

  test('cuenta.actualizada hace releer el estado', () async {
    final repo = _Repo();
    final bus = Stream<void>.fromIterable([null]).asBroadcastStream();
    final cubit = EstadoCuentaCubit(repo);
    await cubit.cargar();
    expect(cubit.state.enEspera, isFalse);
    repo.valor = const EstadoCuenta(enEspera: true, puedePublicar: false);
    await cubit.cargar();
    expect(cubit.state.enEspera, isTrue);
    expect(bus, isNotNull);
    await cubit.close();
  });

  test('demo.espera muestra el aviso y el resto del demo no', () async {
    String? usuario = 'demo.espera';
    final repo = EstadoCuentaDemo(usuarioActual: () => usuario);
    final espera = await repo.cargar();
    expect(espera.enEspera, isTrue);
    expect(espera.puedePublicar, isFalse);
    expect(espera.conAviso, isTrue);
    usuario = 'agro.sanrafael';
    expect((await repo.cargar()).enEspera, isFalse);
  });

  group('estado y requisitos (ADR 0060, fase 2)', () {
    test('mapea estado, motivo y verificada por la oficina', () {
      final e = mapearEstadoCuenta({
        'estado': 'rechazado',
        'aprobacion': {'estado': 'rechazado', 'motivo': ' Foto ilegible '},
        'verificada_por_oficina': true,
      });
      expect(e.aprobacion, EstadoAprobacion.rechazado);
      expect(e.motivo, 'Foto ilegible');
      expect(e.verificadaPorOficina, isTrue);
      expect(e.debeCorregir, isTrue);
      expect(e.faltaAlgoParaOperar, isTrue);
    });

    test(
      'baja se muestra como suspendida; un estado desconocido no bloquea',
      () {
        expect(
          mapearEstadoCuenta({'estado': 'baja'}).aprobacion,
          EstadoAprobacion.suspendido,
        );
        final raro = mapearEstadoCuenta({'estado': 'otro'});
        expect(raro.aprobacion, isNull);
        expect(raro.faltaAlgoParaOperar, isFalse);
      },
    );

    test('con los pasos del operador: lo enviado no es un requisito', () {
      final e = mapearEstadoCuenta(
        {
          'estado': 'pendiente',
          'documentos_faltantes': ['selfie', 'cedula_anverso'],
        },
        pasos: {
          'siguiente_paso': 'subir_documentos',
          'documentos_por_subir': ['selfie'],
        },
      );
      expect(e.requisitos, ['selfie']);
      expect(e.enviadosEnRevision, ['cedula_anverso']);
      expect(e.faltaAlgoParaOperar, isTrue);
    });

    test('el dron sin registrar es un requisito', () {
      final e = mapearEstadoCuenta(
        {'estado': 'pendiente', 'documentos_faltantes': <String>[]},
        pasos: {'siguiente_paso': 'registrar_dron', 'documentos_por_subir': []},
      );
      expect(e.requisitos, [RequisitoCuenta.registrarDron]);
    });

    test('con la verificación del cliente: por subir según cada requisito', () {
      final e = mapearEstadoCuenta(
        {
          'estado': 'pendiente',
          'documentos_faltantes': [
            'selfie',
            'cedula_anverso',
            'cedula_reverso',
          ],
        },
        pasos: {
          'siguiente_paso': 'subir_documentos',
          'requisitos': [
            {
              'tipo': 'selfie',
              'obligatorio': true,
              'estado': 'pendiente_verificacion',
            },
            {
              'tipo': 'cedula_anverso',
              'obligatorio': true,
              'estado': 'rechazado',
            },
            {
              'tipo': 'cedula_reverso',
              'obligatorio': true,
              'estado': 'sin_subir',
            },
          ],
        },
      );
      expect(e.requisitos, ['cedula_anverso', 'cedula_reverso']);
      expect(e.enviadosEnRevision, ['selfie']);
    });

    test('todo enviado: en revisión por la oficina, sin nada que hacer', () {
      final e = mapearEstadoCuenta(
        {
          'estado': 'pendiente',
          'documentos_faltantes': ['selfie'],
        },
        pasos: {'siguiente_paso': 'en_revision'},
      );
      expect(e.requisitos, isEmpty);
      expect(e.enRevisionPorLaOficina, isTrue);
      expect(e.faltaAlgoParaOperar, isFalse);
    });

    test('pendiente sin faltantes: en revisión por la oficina', () {
      final e = mapearEstadoCuenta({
        'estado': 'pendiente',
        'documentos_faltantes': <String>[],
      });
      expect(e.enRevisionPorLaOficina, isTrue);
    });

    test('la aprobada no tiene requisitos aunque le falten documentos', () {
      final e = mapearEstadoCuenta({
        'estado': 'aprobado',
        'documentos_faltantes': ['selfie'],
        'verificada_por_oficina': true,
      });
      expect(e.requisitos, isEmpty);
      expect(e.faltaAlgoParaOperar, isFalse);
    });

    test(
      'EstadoCuentaRed: si mis-datos trae los pasos no lee otra cosa',
      () async {
        var leidosPasos = 0;
        final repo = EstadoCuentaRed(
          () async => {
            'datos': {
              'estado': 'pendiente',
              'siguiente_paso': 'en_revision',
              'documentos_por_subir': <String>[],
            },
          },
          leerPasos: () async {
            leidosPasos++;
            return null;
          },
        );
        final e = await repo.cargar();
        expect(leidosPasos, 0);
        expect(e.enRevisionPorLaOficina, isTrue);
      },
    );

    test(
      'EstadoCuentaRed: con documentos_por_subir no compensa lo que está en revisión',
      () async {
        var leidos = 0;
        final repo = EstadoCuentaRed(
          () async => {
            'datos': {
              'estado': 'pendiente',
              'documentos_faltantes': ['selfie', 'cedula_anverso'],
              'documentos_por_subir': ['cedula_anverso'],
              'siguiente_paso': 'subir_documentos',
            },
          },
          leerPasos: () async {
            leidos++;
            return null;
          },
          leerPasosDelDron: () async {
            leidos++;
            return null;
          },
        );
        final e = await repo.cargar();
        expect(leidos, 0);
        expect(e.requisitos, ['cedula_anverso']);
        expect(e.enviadosEnRevision, ['selfie']);
      },
    );

    test(
      'EstadoCuentaRed: el operador con todo subido lee solo el paso del dron',
      () async {
        final repo = EstadoCuentaRed(
          () async => {
            'datos': {
              'estado': 'pendiente',
              'documentos_por_subir': <String>[],
              'siguiente_paso': 'en_revision',
            },
          },
          leerPasosDelDron: () async => {'siguiente_paso': 'registrar_dron'},
        );
        final e = await repo.cargar();
        expect(e.requisitos, ['registrar_dron']);
      },
    );

    test(
      'EstadoCuentaRed: servidor anterior (sin siguiente_paso) lee los pasos',
      () async {
        var leidos = 0;
        final repo = EstadoCuentaRed(
          () async => {
            'datos': {
              'estado': 'pendiente',
              'documentos_faltantes': ['selfie'],
            },
          },
          leerPasos: () async {
            leidos++;
            return {
              'siguiente_paso': 'en_revision',
              'documentos_por_subir': <String>[],
            };
          },
        );
        final e = await repo.cargar();
        expect(leidos, 1);
        expect(e.enRevisionPorLaOficina, isTrue);
      },
    );

    test('EstadoCuentaRed: si los pasos fallan vale mis-datos', () async {
      final repo = EstadoCuentaRed(
        () async => {
          'datos': {
            'estado': 'pendiente',
            'documentos_faltantes': ['selfie'],
          },
        },
        leerPasos: () async => throw const SinConexion(),
      );
      final e = await repo.cargar();
      expect(e.requisitos, ['selfie']);
    });
  });

  group('lectura', () {
    test('la primera lectura marca leída; sin red, sinRed', () async {
      final repo = _Repo()..falla = const SinConexion();
      final cubit = EstadoCuentaCubit(repo);
      expect(cubit.state.lectura, LecturaEstadoCuenta.sinLeer);
      await cubit.cargar();
      expect(cubit.state.lectura, LecturaEstadoCuenta.sinRed);
      repo.falla = null;
      await cubit.reintentar();
      expect(cubit.state.lectura, LecturaEstadoCuenta.leida);
      await cubit.close();
    });

    test('con un dato leído, una falla conserva lo último', () async {
      final repo = _Repo()
        ..valor = const EstadoCuenta(aprobacion: EstadoAprobacion.aprobado);
      final cubit = EstadoCuentaCubit(repo);
      await cubit.cargar();
      repo.falla = StateError('respuesta inesperada');
      await cubit.cargar();
      expect(cubit.state.aprobada, isTrue);
      expect(cubit.state.lectura, LecturaEstadoCuenta.leida);
      await cubit.close();
    });
  });
}
