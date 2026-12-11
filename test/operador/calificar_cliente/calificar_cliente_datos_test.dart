// Calificar al cliente (operador): el mapeo de `CalificacionesDelServicio` y
// `Calificacion`, las llamadas a la API (el catálogo y el plazo vienen del
// servidor), la demo y el cubit con sus estados (carga, sin red, ya
// calificaste, plazo vencido, envío, conflicto). Los cuerpos reproducen los
// ejemplos de `docs/api/openapi.yaml` de `agroya-web`.

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/calificar_cliente/data/calificar_cliente_demo.dart';
import 'package:agroya/operador/calificar_cliente/data/calificar_cliente_red.dart';
import 'package:agroya/operador/calificar_cliente/data/mapeo_calificacion_cliente.dart';
import 'package:agroya/operador/calificar_cliente/domain/calificacion_cliente.dart';
import 'package:agroya/nucleo/calificar/domain/calificacion.dart';
import 'package:agroya/nucleo/calificar/presentation/calificar_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, dynamic> _calificacion({int estrellas = 4}) => {
  'id': 17,
  'uuid_cliente': 'b6a8a1c4-4f1d-5b0e-9c0a-111111111111',
  'solicitud_id': 16,
  'sujeto_tipo': 'cliente',
  'sujeto_id': 4,
  'estrellas': estrellas,
  'etiquetas': ['puntualidad', 'acceso_lote'],
  'comentario': 'Todo claro',
  'estado': 'visible',
  'creada_en': '2026-12-08T10:00:00-04:00',
};

Map<String, dynamic> _estado({
  bool puede = true,
  bool conCalificacion = false,
}) => {
  'puede_calificar': puede,
  'vence_en': '2026-12-15T10:00:00-04:00',
  'plazo_dias': 7,
  'sujetos': [
    {
      'tipo': 'cliente',
      'id': 4,
      'nombre': 'Marcelo Vaca',
      'calificacion': conCalificacion ? _calificacion() : null,
    },
  ],
  'etiquetas': [
    'puntualidad',
    'comunicacion',
    'orden_lote',
    'acceso_lote',
    'claridad_pedido',
  ],
};

class _Falso implements CalificarClienteRepositorio {
  EstadoCalificacionCliente estadoActual = const EstadoCalificacionCliente(
    puedeCalificar: true,
    plazoDias: 7,
    etiquetas: ['puntualidad', 'acceso_lote'],
    nombre: 'Marcelo Vaca',
  );
  Object? fallaEstado;
  Object? fallaCalificar;
  final enviadas = <(int, Set<String>, String?)>[];

  @override
  Future<EstadoCalificacionCliente> estado(int solicitudId) async {
    if (fallaEstado != null) throw fallaEstado!;
    return estadoActual;
  }

  @override
  Future<CalificacionDada> calificar(
    int solicitudId, {
    required int estrellas,
    Set<String> etiquetas = const {},
    String? comentario,
  }) async {
    if (fallaCalificar != null) throw fallaCalificar!;
    enviadas.add((estrellas, etiquetas, comentario));
    return CalificacionDada(
      estrellas: estrellas,
      etiquetas: etiquetas.toList(),
      comentario: comentario,
    );
  }
}

void main() {
  group('MapeoCalificacionCliente', () {
    test('lee el plazo, el catálogo y el cliente del servidor', () {
      final e = MapeoCalificacionCliente.estado(_estado());
      expect(e.puedeCalificar, isTrue);
      expect(e.plazoDias, 7);
      expect(e.venceEn, isNotNull);
      expect(e.nombre, 'Marcelo Vaca');
      expect(e.etiquetas, [
        'puntualidad',
        'comunicacion',
        'orden_lote',
        'acceso_lote',
        'claridad_pedido',
      ]);
      expect(e.yaCalificada, isFalse);
    });

    test('con calificación dada, «ya calificaste»', () {
      final e = MapeoCalificacionCliente.estado(
        _estado(puede: false, conCalificacion: true),
      );
      expect(e.puedeCalificar, isFalse);
      expect(e.yaCalificada, isTrue);
      expect(e.calificacion!.estrellas, 4);
      expect(e.calificacion!.etiquetas, ['puntualidad', 'acceso_lote']);
      expect(e.calificacion!.comentario, 'Todo claro');
      expect(e.calificacion!.creadaEn, isNotNull);
    });

    test('un trabajo sin completar llega sin plazo', () {
      final e = MapeoCalificacionCliente.estado({
        'puede_calificar': false,
        'vence_en': null,
        'plazo_dias': 7,
        'sujetos': <Object>[],
        'etiquetas': <Object>[],
      });
      expect(e.venceEn, isNull);
      expect(e.puedeCalificar, isFalse);
      expect(e.nombre, isNull);
    });

    test('una calificación sin estrellas no es una calificación', () {
      expect(MapeoCalificacionCliente.calificacion({'id': 1}), isNull);
      expect(MapeoCalificacionCliente.calificacion(null), isNull);
    });
  });

  group('CalificarClienteRed', () {
    late EntornoRed e;
    late CalificarClienteRed repo;

    setUp(() {
      e = EntornoRed();
      repo = CalificarClienteRed(MarketplaceHttp(e.api));
    });

    test('estado lee GET calificar-cliente', () async {
      e.servidor.responder(
        'GET',
        '/api/solicitudes/16/calificar-cliente',
        cuerpo: _estado(),
      );
      final estado = await repo.estado(16);
      expect(estado.etiquetas, contains('orden_lote'));
    });

    test(
      'calificar envía estrellas, etiquetas y comentario recortado',
      () async {
        e.servidor.responder(
          'POST',
          '/api/solicitudes/16/calificar-cliente',
          codigo: 201,
          cuerpo: {'calificacion': _calificacion()},
        );
        final dada = await repo.calificar(
          16,
          estrellas: 4,
          etiquetas: {'puntualidad', 'acceso_lote'},
          comentario: '  Todo claro  ',
        );
        expect(dada.estrellas, 4);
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

    test('sin comentario no manda el campo', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/calificar-cliente',
        codigo: 201,
        cuerpo: {'calificacion': _calificacion()},
      );
      await repo.calificar(16, estrellas: 5, comentario: '   ');
      final cuerpo =
          e.servidor
                  .de('POST', '/api/solicitudes/16/calificar-cliente')
                  .single
                  .cuerpo!
              as Map;
      expect(cuerpo.containsKey('comentario'), isFalse);
    });

    test('el reintento manda la misma clave de idempotencia', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/calificar-cliente',
        cuerpo: {'calificacion': _calificacion()},
      );
      await repo.calificar(16, estrellas: 5);
      await repo.calificar(16, estrellas: 5);
      final claves = e.servidor
          .de('POST', '/api/solicitudes/16/calificar-cliente')
          .map((p) => (p.cuerpo! as Map)['uuid_cliente'])
          .toSet();
      expect(claves, hasLength(1));
    });

    test('un 409 llega como rechazo con su código', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/calificar-cliente',
        codigo: 409,
        cuerpo: {'message': 'Ya calificaste al cliente.'},
      );
      await expectLater(
        repo.calificar(16, estrellas: 5),
        throwsA(
          isA<OperacionRechazada>().having((x) => x.codigo, 'codigo', 409),
        ),
      );
    });

    test('un 422 de plazo trae el mensaje del servidor', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/calificar-cliente',
        codigo: 422,
        cuerpo: {'message': 'Pasó el plazo para calificar.'},
      );
      await expectLater(
        repo.calificar(16, estrellas: 5),
        throwsA(
          isA<OperacionRechazada>().having(
            (x) => x.mensaje,
            'mensaje',
            'Pasó el plazo para calificar.',
          ),
        ),
      );
    });

    test('sin red lanza SinConexion', () async {
      e.servidor.sinRed = true;
      await expectLater(repo.estado(16), throwsA(isA<SinConexion>()));
      await expectLater(
        repo.calificar(16, estrellas: 5),
        throwsA(isA<SinConexion>()),
      );
    });
  });

  group('CalificarClienteDemo', () {
    test('guarda una vez y la segunda da 409', () async {
      final demo = CalificarClienteDemo(latencia: Duration.zero);
      expect((await demo.estado(8)).puedeCalificar, isTrue);
      await demo.calificar(8, estrellas: 5, etiquetas: {'puntualidad'});
      final despues = await demo.estado(8);
      expect(despues.yaCalificada, isTrue);
      expect(despues.puedeCalificar, isFalse);
      await expectLater(
        demo.calificar(8, estrellas: 1),
        throwsA(
          isA<OperacionRechazada>().having((x) => x.codigo, 'codigo', 409),
        ),
      );
    });

    test('plazo vencido y sin red', () async {
      final demo = CalificarClienteDemo(latencia: Duration.zero)
        ..plazoVencido = true;
      expect((await demo.estado(8)).puedeCalificar, isFalse);
      await expectLater(
        demo.calificar(8, estrellas: 5),
        throwsA(
          isA<OperacionRechazada>().having((x) => x.codigo, 'codigo', 422),
        ),
      );
      demo.sinRed = true;
      await expectLater(demo.estado(8), throwsA(isA<SinConexion>()));
    });
  });

  group('CalificarCubit', () {
    late _Falso repo;
    late CalificarCubit cubit;

    setUp(() {
      repo = _Falso();
      cubit = CalificarCubit(_Fuente(repo, 16));
    });
    tearDown(() => cubit.close());

    test('carga el estado del servidor', () async {
      expect(cubit.state.cargando, isTrue);
      await cubit.cargar();
      expect(cubit.state.cargando, isFalse);
      expect(cubit.state.estado!.etiquetas, ['puntualidad', 'acceso_lote']);
    });

    test('sin red al cargar guarda la falla y se puede reintentar', () async {
      repo.fallaEstado = const SinConexion();
      await cubit.cargar();
      expect(cubit.state.falla, isA<SinConexion>());
      repo.fallaEstado = null;
      await cubit.cargar();
      expect(cubit.state.falla, isNull);
      expect(cubit.state.estado, isNotNull);
    });

    test('no se envía sin estrella ni con el plazo vencido', () async {
      await cubit.cargar();
      expect(cubit.state.puedeEnviar, isFalse);
      cubit.elegirEstrellas(3);
      expect(cubit.state.puedeEnviar, isTrue);

      final vencido = CalificarCubit(
        _Fuente(
          _Falso()
            ..estadoActual = const EstadoCalificacionCliente(
              puedeCalificar: false,
              plazoDias: 7,
              etiquetas: [],
            ),
          16,
        ),
      );
      addTearDown(vencido.close);
      await vencido.cargar();
      vencido.elegirEstrellas(5);
      expect(vencido.state.puedeEnviar, isFalse);
    });

    test('las estrellas se acotan de 1 a 5', () async {
      await cubit.cargar();
      cubit.elegirEstrellas(9);
      expect(cubit.state.estrellas, 5);
      cubit.elegirEstrellas(0);
      expect(cubit.state.estrellas, 1);
    });

    test('las etiquetas se marcan y se quitan', () async {
      await cubit.cargar();
      cubit.alternarEtiqueta('puntualidad');
      cubit.alternarEtiqueta('acceso_lote');
      cubit.alternarEtiqueta('puntualidad');
      expect(cubit.state.etiquetas, {'acceso_lote'});
    });

    test('enviar guarda y deja «ya calificaste»', () async {
      await cubit.cargar();
      cubit
        ..elegirEstrellas(4)
        ..alternarEtiqueta('puntualidad')
        ..cambiarComentario('Todo claro');
      await cubit.enviar();
      expect(repo.enviadas, hasLength(1));
      expect(repo.enviadas.single.$1, 4);
      expect(repo.enviadas.single.$2, {'puntualidad'});
      expect(repo.enviadas.single.$3, 'Todo claro');
      expect(cubit.state.enviada, isTrue);
      expect(cubit.state.estado!.yaCalificada, isTrue);
      expect(cubit.state.enviando, isFalse);
    });

    test('sin red al enviar no pierde lo escrito y deja reintentar', () async {
      await cubit.cargar();
      cubit
        ..elegirEstrellas(5)
        ..cambiarComentario('Excelente');
      repo.fallaCalificar = const SinConexion();
      await cubit.enviar();
      expect(cubit.state.fallaEnvio, isA<SinConexion>());
      expect(cubit.state.estrellas, 5);
      expect(cubit.state.comentario, 'Excelente');
      expect(cubit.state.estado!.yaCalificada, isFalse);
      repo.fallaCalificar = null;
      await cubit.enviar();
      expect(cubit.state.enviada, isTrue);
      expect(cubit.state.fallaEnvio, isNull);
    });

    test('un 409 lee lo que quedó guardado', () async {
      await cubit.cargar();
      cubit.elegirEstrellas(5);
      repo
        ..fallaCalificar = const OperacionRechazada('Ya.', codigo: 409)
        ..estadoActual = const EstadoCalificacionCliente(
          puedeCalificar: false,
          plazoDias: 7,
          etiquetas: [],
          calificacion: CalificacionDada(estrellas: 3, etiquetas: []),
        );
      await cubit.enviar();
      expect(cubit.state.estado!.yaCalificada, isTrue);
      expect(cubit.state.estado!.calificacion!.estrellas, 3);
    });
  });
}

/// El trabajo [_id] de un repositorio del operador como fuente compartida.
class _Fuente implements FuenteCalificar {
  _Fuente(this._repo, this._id);

  final CalificarClienteRepositorio _repo;
  final int _id;

  @override
  Future<EstadoCalificacion> estado() => _repo.estado(_id);

  @override
  Future<CalificacionDada> calificar({
    required int estrellas,
    Set<String> etiquetas = const {},
    String? comentario,
  }) => _repo.calificar(
    _id,
    estrellas: estrellas,
    etiquetas: etiquetas,
    comentario: comentario,
  );
}
