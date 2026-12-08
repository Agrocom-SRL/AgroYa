// Rescindir el contrato: la llamada en línea, el cubit con sus errores y la
// demo. La calificación al cliente vive en `test/operador/calificar_cliente/`.

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/contratos/data/acciones_contrato_demo.dart';
import 'package:agroya/operador/contratos/data/acciones_contrato_red.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/acciones_contrato_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

class _Falso implements AccionesContratoRepositorio {
  Object? falla;
  final rescindidos = <(int, String)>[];

  @override
  Future<void> rescindir(int solicitudId, {required String motivo}) async {
    if (falla != null) throw falla!;
    rescindidos.add((solicitudId, motivo));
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
        cuerpo: {'message': 'Este trabajo no es tuyo.'},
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

    test('la calificación registrada deja el contrato calificado', () {
      expect(cubit.state.calificado, isFalse);
      cubit.calificacionRegistrada();
      expect(cubit.state.calificado, isTrue);
      expect(cubit.state.rescindido, isFalse);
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
  });
}
