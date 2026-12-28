import 'package:agroya/nucleo/cuenta/estado/data/mapeo_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show Dron, EstadoAprobacion, EstadoFotoDron, FotoDelDron;
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../operador/dron/dobles_drones.dart';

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

  group('requisitos, drones y aptitud de mis-datos (ADR 0064)', () {
    Map<String, Object?> datos({
      String estado = 'aprobado',
      String dron = 'aprobado',
      bool faltanFotos = false,
      Object? aptitud = const {'apto': true, 'motivos': <String>[]},
    }) => {
      'estado': estado,
      'siguiente_paso': 'listo',
      'documentos_por_subir': <String>[],
      'requisitos': [
        {'codigo': 'selfie', 'estado': 'aprobado', 'motivo_rechazo': null},
      ],
      'drones': [
        {
          'id': 7,
          'nombre': 'DJI Agras T40',
          'estado': dron,
          'fotos': faltanFotos ? 0 : 2,
          'faltan_fotos': faltanFotos,
          'principal': dron == 'aprobado',
        },
      ],
      'aptitud': aptitud,
    };

    test('todo en orden: nada que avisar', () {
      final e = mapearEstadoCuenta(datos());
      expect(e.conAviso, isFalse);
      expect(e.sinEquipoApto, isFalse);
      expect(e.dronesDeLaCuenta!.single.principal, isTrue);
    });

    test('un dron rechazado es algo por hacer, sin esperar el detalle', () {
      final e = mapearEstadoCuenta(datos(dron: 'rechazado'));
      expect(e.dronesRechazados.single.nombre, 'DJI Agras T40');
      expect(e.hayAlgoPorHacer, isTrue);
      expect(e.faltaAlgoParaOperar, isFalse);
      final completo = e.conDetalle(
        drones: [
          dronDePrueba(
            '7',
            aprobacion: EstadoAprobacion.rechazado,
            motivo: 'Datos errados',
          ),
        ],
      );
      expect(completo.dronesRechazados.single.motivo, 'Datos errados');
    });

    test('las fotos que faltan son un aviso, nunca un bloqueo', () {
      final e = mapearEstadoCuenta(datos(faltanFotos: true));
      expect(e.faltanFotosDelDron, isTrue);
      expect(e.hayAlgoPorHacer, isFalse);
      expect(e.sinEquipoApto, isFalse);
      // A quien no las gestiona no se le piden.
      final ajeno = e.conDetalle(
        drones: [dronDePrueba('7', fotosLeidas: false)],
      );
      expect(ajeno.faltanFotosDelDron, isFalse);
    });

    test('sin equipo apto: avisa el porqué solo con la cuenta aprobada', () {
      const aptitud = {
        'apto': false,
        'motivos': ['dron_no_aprobado'],
      };
      final e = mapearEstadoCuenta(datos(aptitud: aptitud));
      expect(e.conAviso, isTrue);
      expect(e.motivosNoApto, ['dron_no_aprobado']);
      final pendiente = mapearEstadoCuenta(
        datos(estado: 'pendiente', aptitud: aptitud),
      );
      expect(pendiente.motivosNoApto, isEmpty);
    });

    test('el motivo ya pedido en «Qué falta» no se repite', () {
      final e = mapearEstadoCuenta({
        ...datos(
          aptitud: const {
            'apto': false,
            'motivos': ['documentos_operador_incompletos', 'sin_dron'],
          },
        ),
        'siguiente_paso': 'registrar_dron',
        'documentos_por_subir': ['selfie'],
      });
      expect(e.sinEquipoApto, isTrue);
      expect(e.motivosNoApto, isEmpty);
    });

    test('el motivo del rechazo viene en requisitos: no lee la verificación '
        'ni lo pisa una lectura anterior', () async {
      var leidas = 0;
      final repo = EstadoCuentaRed(
        () async => {
          'datos': {
            ...datos(),
            'documentos_por_subir': ['cedula_anverso'],
            'requisitos': [
              {
                'codigo': 'cedula_anverso',
                'estado': 'rechazado',
                'motivo_rechazo': 'Borrosa.',
              },
            ],
          },
        },
        leerVerificacion: () async {
          leidas++;
          return null;
        },
      );
      final e = await repo.completar(
        (await repo.cargar()).conDetalle(rechazos: {'selfie': 'Vieja'}),
      );
      expect(leidas, 0);
      expect(e.rechazos, {'cedula_anverso': 'Borrosa.'});
    });

    test('un servidor anterior no envía nada de esto', () {
      final e = mapearEstadoCuenta({'estado': 'aprobado'});
      expect(e.aptitud, isNull);
      expect(e.dronesDeLaCuenta, isNull);
      expect(e.rechazosLeidos, isFalse);
      expect(e.conAviso, isFalse);
    });

    test('la cuenta de cliente: sin drones ni aptitud', () {
      final e = mapearEstadoCuenta({
        'estado': 'aprobado',
        'drones': <Object?>[],
        'aptitud': null,
      });
      expect(e.conAviso, isFalse);
      expect(e.faltanFotosDelDron, isFalse);
    });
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

    test('a la aprobada se le recuerda lo que falta sin retenerla', () {
      final e = mapearEstadoCuenta({
        'estado': 'aprobado',
        'documentos_faltantes': ['selfie'],
        'verificada_por_oficina': true,
      });
      expect(e.requisitos, ['selfie']);
      expect(e.conAviso, isTrue);
      expect(e.faltaAlgoParaOperar, isFalse);
    });

    test('las fotos del dron son un aviso: no retienen (ADR 0063)', () {
      for (final estado in ['pendiente', 'aprobado']) {
        final e = mapearEstadoCuenta({
          'estado': estado,
          'siguiente_paso': 'subir_fotos_dron',
          'documentos_por_subir': <String>[],
        });
        expect(e.requisitos, isEmpty);
        expect(e.faltanFotosDelDron, isTrue);
        expect(e.faltaAlgoParaOperar, isFalse);
      }
    });

    test('sin dron registrado sí falta algo; esperar su revisión, no', () {
      EstadoCuenta con(String paso) => mapearEstadoCuenta({
        'estado': 'pendiente',
        'siguiente_paso': paso,
        'documentos_por_subir': <String>[],
      });
      expect(con('registrar_dron').faltaAlgoParaOperar, isTrue);
      expect(con('esperar_revision_dron').faltaAlgoParaOperar, isFalse);
      expect(con('esperar_revision_dron').requisitos, isEmpty);
    });

    test('faltan fotos solo si se pudieron leer y ninguna vale', () {
      const rechazada = FotoDelDron(id: 1, estado: EstadoFotoDron.rechazada);
      const enviada = FotoDelDron(id: 2, estado: EstadoFotoDron.enRevision);
      bool faltan(Dron d) => EstadoCuenta(
        siguientePaso: 'subir_fotos_dron',
        drones: [d],
      ).faltanFotosDelDron;
      expect(faltan(dronDePrueba('1')), isTrue);
      expect(faltan(dronDePrueba('1', fotos: const [rechazada])), isTrue);
      expect(
        faltan(dronDePrueba('1', fotos: const [rechazada, enviada])),
        isFalse,
      );
      // El operador de una empresa no las puede leer ni subir.
      expect(faltan(dronDePrueba('1', fotosLeidas: false)), isFalse);
    });

    test('el detalle separa lo rechazado, con su motivo, de lo no enviado', () {
      final rechazos = mapearRechazos({
        'documentos': [
          {'tipo': 'selfie', 'estado': 'rechazado', 'motivo_rechazo': 'Oscura'},
          // Una anterior del mismo tipo no manda.
          {'tipo': 'selfie', 'estado': 'aprobado'},
          {'tipo': 'cedula_anverso', 'estado': 'en_revision'},
          {'tipo': 'cedula_anverso', 'estado': 'rechazado'},
        ],
      });
      expect(rechazos, {'selfie': 'Oscura'});
      final e = const EstadoCuenta(
        documentosPorSubir: ['selfie', 'cedula_reverso'],
      ).conDetalle(rechazos: rechazos);
      expect(e.rechazados, ['selfie']);
      expect(e.sinEnviar, ['cedula_reverso']);
      // Reenviada: deja de figurar como rechazada.
      final despues = const EstadoCuenta(
        documentosPorSubir: ['cedula_reverso'],
      ).conDetalle(rechazos: rechazos);
      expect(despues.rechazados, isEmpty);
    });

    test('completar: lee la verificación solo si falta algo por subir y '
        'conserva lo que ya sabía si una lectura falla', () async {
      var verificaciones = 0;
      final repo = EstadoCuentaRed(
        () async => {'datos': <String, dynamic>{}},
        leerVerificacion: () async {
          verificaciones++;
          throw const SinConexion();
        },
        leerDrones: () async => [dronDePrueba('9')],
      );
      final listo = await repo.completar(
        const EstadoCuenta(documentosPorSubir: []),
      );
      expect(verificaciones, 0);
      expect(listo.drones!.single.id, '9');
      final conRechazo = await repo.completar(
        const EstadoCuenta(
          documentosPorSubir: ['selfie'],
          rechazos: {'selfie': 'Oscura'},
        ),
      );
      expect(verificaciones, 1);
      expect(conRechazo.rechazados, ['selfie']);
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
