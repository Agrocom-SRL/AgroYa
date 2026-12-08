// Rescindir el contrato y calificar al cliente: la llamada en línea, el
// cubit con sus errores y la demo.

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/contratos/data/acciones_contrato_demo.dart';
import 'package:agroya/operador/contratos/data/acciones_contrato_red.dart';
import 'package:agroya/operador/contratos/domain/acciones_contrato.dart';
import 'package:agroya/operador/contratos/presentation/acciones_contrato_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

class _Falso implements AccionesContratoRepositorio {
  Object? falla;
  final calificados = <(int, int, Set<EtiquetaCliente>, String?)>[];

  @override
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
