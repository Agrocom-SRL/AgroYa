// Rescindir el contrato y calificar al cliente: la llamada en línea, el
// cubit con sus errores y la demo.

import 'package:agrocom_field/l10n/app_localizations_es.dart';
import 'package:agrocom_field/nucleo/api/marketplace_http.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/falla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/contratos/data/acciones_contrato_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/contratos/data/acciones_contrato_red.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/contratos/data/contratos_demo.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/contratos/domain/acciones_contrato.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/contratos/domain/contrato.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/contratos/presentation/acciones_contrato_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../cliente/red/dobles_red.dart';

class _Falso implements AccionesContratoRepositorio {
  Object? falla;
  final rescindidos = <(int, String)>[];
  final calificados = <(int, int, Set<EtiquetaCliente>, String?)>[];

  @override
  Future<void> rescindir(int solicitudId, {required String motivo}) async {
    if (falla != null) throw falla!;
    rescindidos.add((solicitudId, motivo));
  }

  @override
  Future<void> calificarCliente(
    int solicitudId, {
    required int estrellas,
    Set<EtiquetaCliente> etiquetas = const {},
    String? comentario,
  }) async {
    if (falla != null) throw falla!;
    calificados.add((solicitudId, estrellas, etiquetas, comentario));
  }
}

void main() {
  group('AccionesContratoRed', () {
    late EntornoRed e;
    late AccionesContratoRed repo;

    setUp(() {
      e = EntornoRed();
      repo = AccionesContratoRed(MarketplaceHttp(e.api));
    });

    test('rescindir envía el motivo recortado a la solicitud', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/rescindir',
        cuerpo: {
          'solicitud': {'id': 16, 'estado': 'cancelada'},
        },
      );
      await repo.rescindir(16, motivo: '  El dron quedó sin reparar.  ');
      final cuerpo =
          e.servidor.de('POST', '/api/solicitudes/16/rescindir').single.cuerpo!
              as Map;
      expect(cuerpo, {'motivo': 'El dron quedó sin reparar.'});
    });

    test('un 409 estado_no_permite_rescindir llega con su código', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/rescindir',
        codigo: 409,
        cuerpo: {
          'message': 'El servicio ya terminó.',
          'codigo': 'estado_no_permite_rescindir',
        },
      );
      await expectLater(
        repo.rescindir(16, motivo: 'Motivo suficiente'),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 409)
              .having((x) => x.motivo, 'motivo', 'estado_no_permite_rescindir'),
        ),
      );
    });

    test('un 403 y un 422 traen su mensaje', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/rescindir',
        codigo: 403,
        cuerpo: {'message': 'Este contrato no es tuyo.'},
      );
      await expectLater(
        repo.rescindir(16, motivo: 'Motivo suficiente'),
        throwsA(
          isA<OperacionRechazada>().having((x) => x.codigo, 'codigo', 403),
        ),
      );
      e.servidor.responder(
        'POST',
        '/api/solicitudes/17/rescindir',
        codigo: 422,
        cuerpo: {'message': 'El motivo es muy corto.'},
      );
      await expectLater(
        repo.rescindir(17, motivo: 'corto'),
        throwsA(
          isA<OperacionRechazada>().having(
            (x) => x.mensaje,
            'mensaje',
            'El motivo es muy corto.',
          ),
        ),
      );
    });

    test('sin red lanza SinConexion', () async {
      e.servidor.sinRed = true;
      await expectLater(
        repo.rescindir(16, motivo: 'Motivo suficiente'),
        throwsA(isA<SinConexion>()),
      );
    });

    test(
      'calificar al cliente envía estrellas y etiquetas del catálogo',
      () async {
        e.servidor.responder(
          'POST',
          '/api/solicitudes/16/calificar-cliente',
          codigo: 201,
          cuerpo: {
            'calificacion': {'id': 1},
          },
        );
        await repo.calificarCliente(
          16,
          estrellas: 4,
          etiquetas: {EtiquetaCliente.puntualidad, EtiquetaCliente.accesoLote},
          comentario: '  Todo claro  ',
        );
        final cuerpo =
            e.servidor
                    .de('POST', '/api/solicitudes/16/calificar-cliente')
                    .single
                    .cuerpo!
                as Map;
        expect(cuerpo['estrellas'], 4);
        expect(cuerpo['etiquetas'], ['puntualidad', 'acceso_lote']);
        expect(cuerpo['comentario'], 'Todo claro');
        expect(cuerpo['uuid_cliente'], isA<String>());
      },
    );

    test('el reintento manda la misma clave de idempotencia', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/calificar-cliente',
        cuerpo: {
          'calificacion': {'id': 1},
        },
      );
      await repo.calificarCliente(16, estrellas: 5);
      await repo.calificarCliente(16, estrellas: 5);
      final claves = e.servidor
          .de('POST', '/api/solicitudes/16/calificar-cliente')
          .map((p) => (p.cuerpo! as Map)['uuid_cliente'])
          .toSet();
      expect(claves, hasLength(1));
    });
  });

  group('AccionesContratoCubit', () {
    late _Falso repo;
    late AccionesContratoCubit cubit;

    setUp(() {
      repo = _Falso();
      cubit = AccionesContratoCubit(repo, 10, AppLocalizationsEs());
    });
    tearDown(() => cubit.close());

    test('rescindir confirma y deja el contrato rescindido', () async {
      await cubit.rescindir('Motivo suficiente');
      expect(cubit.state.rescindido, isTrue);
      expect(repo.rescindidos, [(10, 'Motivo suficiente')]);
    });

    test('un 409 muestra el mensaje y se puede reintentar', () async {
      repo.falla = const OperacionRechazada(
        'El servidor dijo no.',
        codigo: 409,
        motivo: 'estado_no_permite_rescindir',
      );
      await cubit.rescindir('Motivo suficiente');
      expect(cubit.state.rescindido, isFalse);
      expect(
        cubit.state.rescision.mensaje,
        contains('ya no se puede rescindir'),
      );
      repo.falla = null;
      await cubit.rescindir('Motivo suficiente');
      expect(cubit.state.rescindido, isTrue);
    });

    test('un error con mensaje del servidor lo muestra tal cual', () async {
      repo.falla = const OperacionRechazada('Revisa el motivo.', codigo: 422);
      await cubit.rescindir('Motivo suficiente');
      expect(cubit.state.rescision.mensaje, 'Revisa el motivo.');
      expect(cubit.state.rescision.sinRed, isFalse);
    });

    test('sin red lo dice y no deja nada hecho', () async {
      repo.falla = const SinConexion();
      await cubit.rescindir('Motivo suficiente');
      expect(cubit.state.rescision.sinRed, isTrue);
      expect(cubit.state.rescision.mensaje, contains('No hay conexión'));
      expect(cubit.state.rescindido, isFalse);
    });

    test('calificar guarda y no se repite', () async {
      await cubit.calificar(
        estrellas: 5,
        etiquetas: {EtiquetaCliente.comunicacion},
        comentario: 'Excelente',
      );
      expect(cubit.state.calificado, isTrue);
      await cubit.calificar(estrellas: 1);
      expect(repo.calificados, hasLength(1));
      expect(repo.calificados.single.$2, 5);
    });

    test('calificar sin red deja reintentar', () async {
      repo.falla = const SinConexion();
      await cubit.calificar(estrellas: 4);
      expect(cubit.state.calificacion.sinRed, isTrue);
      expect(cubit.state.calificado, isFalse);
      repo.falla = null;
      await cubit.calificar(estrellas: 4);
      expect(cubit.state.calificado, isTrue);
    });
  });

  group('AccionesContratoDemo', () {
    test(
      'rescindir marca el contrato como rescindido y no se repite',
      () async {
        final contratos = ContratosDemo();
        final demo = AccionesContratoDemo(
          latencia: Duration.zero,
          alRescindir: contratos.marcarRescindido,
        );
        await demo.rescindir(10, motivo: 'Motivo suficiente');
        final lista = await contratos.listar();
        expect(
          lista.firstWhere((c) => c.id == 10).estado,
          EstadoContrato.rescindido,
        );
        await expectLater(
          demo.rescindir(10, motivo: 'Motivo suficiente'),
          throwsA(
            isA<OperacionRechazada>().having(
              (x) => x.motivo,
              'motivo',
              'estado_no_permite_rescindir',
            ),
          ),
        );
      },
    );

    test('calificar y simular sin red', () async {
      final demo = AccionesContratoDemo(latencia: Duration.zero);
      await demo.calificarCliente(8, estrellas: 5);
      expect(demo.calificados[8], 5);
      demo.sinRed = true;
      await expectLater(
        demo.calificarCliente(9, estrellas: 3),
        throwsA(isA<SinConexion>()),
      );
    });
  });
}
