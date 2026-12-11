// Reclamos de un trabajo: el mapeo de `Reclamo` del contrato, las llamadas a
// la API (rutas, cuerpos y rechazos), la demo y el cubit con sus estados
// (carga, sin reclamo, abrir, escribir, retirar, sin red y conflicto).
// Los cuerpos reproducen los ejemplos de `docs/api/openapi.yaml` de
// `agroya-web`.

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/reclamos/data/mapeo_reclamo.dart';
import 'package:agroya/nucleo/reclamos/data/reclamos_demo.dart';
import 'package:agroya/nucleo/reclamos/data/reclamos_red.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:agroya/nucleo/reclamos/presentation/reclamo_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, dynamic> _json({
  String estado = 'abierta',
  String abiertaPor = 'cliente',
  String motivo = 'cobertura_incompleta',
  bool conHilo = true,
}) => {
  'id': 9,
  'solicitud_id': 31,
  'abierta_por': abiertaPor,
  'motivo': motivo,
  'detalle': 'Quedaron franjas sin cubrir en el lado norte',
  'monto_en_reclamo': '3000.50',
  'estado': estado,
  'ronda': 1,
  'responde_antes_de': '2026-12-10T10:00:00-04:00',
  'apelable_hasta': null,
  'creada_en': '2026-12-08T10:00:00-04:00',
  if (conHilo) ...{
    'mensajes': [
      {
        'id': 1,
        'autor_rol': 'soporte',
        'tipo': 'informacion',
        'texto': '¿Puedes decirnos qué franjas?',
        'creado_en': '2026-12-08T11:00:00-04:00',
      },
      {
        'id': 2,
        'autor_rol': 'proveedor',
        'tipo': 'mensaje',
        'texto': 'Terminé a las 15:40.',
        'creado_en': '2026-12-08T12:00:00-04:00',
      },
    ],
    'resoluciones': [
      {
        'ronda': 1,
        'resultado': 'parcial',
        'monto_reembolso': '1200.00',
        'motivo': 'Se repite la franja norte.',
        'derivada_a_seguro': true,
        'resuelta_en': '2026-12-09T09:00:00-04:00',
      },
    ],
  },
};

Reclamo _reclamo({
  int id = 9,
  int solicitudId = 31,
  LadoReclamo lado = LadoReclamo.cliente,
  EstadoReclamo estado = EstadoReclamo.abierta,
}) => Reclamo(
  id: id,
  solicitudId: solicitudId,
  abiertaPor: lado,
  motivo: MotivoReclamo.coberturaIncompleta,
  detalle: 'Faltó cubrir el lado norte.',
  montoEnReclamo: Decimal.parse('0'),
  estado: estado,
  ronda: 1,
  creadaEn: DateTime(2026, 12, 8, 10),
);

class _Falso implements ReclamosRepositorio {
  Reclamo? existente;
  Object? falla;
  Object? fallaAlAbrir;
  final abiertos = <(int, MotivoReclamo, String)>[];
  final mensajes = <String>[];
  var retirados = 0;

  void _revisar() {
    if (falla != null) throw falla!;
  }

  @override
  Future<Reclamo?> delTrabajo(int solicitudId) async {
    _revisar();
    return existente;
  }

  @override
  Future<Reclamo> abrir(
    int solicitudId, {
    required MotivoReclamo motivo,
    required String detalle,
  }) async {
    _revisar();
    if (fallaAlAbrir != null) throw fallaAlAbrir!;
    abiertos.add((solicitudId, motivo, detalle));
    return existente = _reclamo(solicitudId: solicitudId);
  }

  @override
  Future<Reclamo> escribir(int reclamoId, String texto) async {
    _revisar();
    mensajes.add(texto);
    return existente!;
  }

  @override
  Future<Reclamo> retirar(int reclamoId) async {
    _revisar();
    retirados++;
    return existente = _reclamo(estado: EstadoReclamo.retirada);
  }
}

void main() {
  group('MapeoReclamo', () {
    test('lee el reclamo con su conversación y su resolución', () {
      final r = MapeoReclamo.reclamo(_json())!;
      expect(r.id, 9);
      expect(r.solicitudId, 31);
      expect(r.abiertaPor, LadoReclamo.cliente);
      expect(r.motivo, MotivoReclamo.coberturaIncompleta);
      expect(r.estado, EstadoReclamo.abierta);
      expect(r.ronda, 1);
      expect(r.respondeAntesDe, isNotNull);
      expect(r.apelableHasta, isNull);
      expect(r.mensajes, hasLength(2));
      expect(r.mensajes.first.autor, AutorReclamo.soporte);
      expect(r.mensajes.first.tipo, TipoMensajeReclamo.informacion);
      expect(r.mensajes.last.autor, AutorReclamo.proveedor);
      expect(r.resolucion!.resultado, ResultadoReclamo.parcial);
      expect(r.resolucion!.derivadaASeguro, isTrue);
    });

    test('los importes son decimales exactos', () {
      final r = MapeoReclamo.reclamo(_json())!;
      expect(r.montoEnReclamo, Decimal.parse('3000.50'));
      expect(r.resolucion!.montoReembolso, Decimal.parse('1200.00'));
    });

    test('el detalle de la lista (sin mensajes) sale vacío, sin fallar', () {
      final r = MapeoReclamo.reclamo(_json(conHilo: false))!;
      expect(r.mensajes, isEmpty);
      expect(r.resolucion, isNull);
    });

    test('un motivo que esta versión no conoce no rompe la lectura', () {
      final r = MapeoReclamo.reclamo(_json(motivo: 'motivo_nuevo'))!;
      expect(r.motivo, isNull);
    });

    test('un JSON sin lo esencial no es un reclamo', () {
      expect(MapeoReclamo.reclamo(null), isNull);
      expect(MapeoReclamo.reclamo({'id': 1}), isNull);
    });

    test('cada lado ofrece solo sus motivos del contrato', () {
      final cliente = MotivoReclamo.de(LadoReclamo.cliente);
      final proveedor = MotivoReclamo.de(LadoReclamo.proveedor);
      expect(cliente, hasLength(8));
      expect(proveedor, [
        MotivoReclamo.cobroPendiente,
        MotivoReclamo.accesoNegado,
        MotivoReclamo.calificacionAbusiva,
      ]);
    });

    test('solo vivo es abierta o en revisión', () {
      expect(EstadoReclamo.abierta.vivo, isTrue);
      expect(EstadoReclamo.enRevision.vivo, isTrue);
      expect(EstadoReclamo.resuelta.vivo, isFalse);
      expect(EstadoReclamo.retirada.vivo, isFalse);
    });
  });

  group('ReclamosRed', () {
    late EntornoRed e;
    late ReclamosRed repo;

    setUp(() {
      e = EntornoRed();
      repo = ReclamosRed(MarketplaceHttp(e.api));
    });

    test('delTrabajo lee el reclamo de la solicitud', () async {
      e.servidor.responder(
        'GET',
        '/api/solicitudes/31/reclamo',
        cuerpo: {'reclamo': _json()},
      );
      final r = await repo.delTrabajo(31);
      expect(r!.id, 9);
    });

    test('un 404 es «todavía no hay reclamo»', () async {
      e.servidor.responder(
        'GET',
        '/api/solicitudes/31/reclamo',
        codigo: 404,
        cuerpo: {'message': 'No hay reclamo.'},
      );
      expect(await repo.delTrabajo(31), isNull);
    });

    test('sin red, delTrabajo lanza SinConexion', () async {
      e.servidor.sinRed = true;
      await expectLater(repo.delTrabajo(31), throwsA(isA<SinConexion>()));
    });

    test('abrir envía el motivo y el detalle recortado', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/31/reclamos',
        codigo: 201,
        cuerpo: {'reclamo': _json()},
      );
      final r = await repo.abrir(
        31,
        motivo: MotivoReclamo.malaAplicacion,
        detalle: '  Quedaron franjas sin cubrir  ',
      );
      expect(r.id, 9);
      final cuerpo =
          e.servidor.de('POST', '/api/solicitudes/31/reclamos').single.cuerpo!
              as Map;
      expect(cuerpo, {
        'motivo': 'mala_aplicacion',
        'detalle': 'Quedaron franjas sin cubrir',
      });
    });

    test('un 422 de plazo vencido llega con el mensaje del servidor', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/31/reclamos',
        codigo: 422,
        cuerpo: {'message': 'Pasó el plazo para reclamar este trabajo.'},
      );
      await expectLater(
        repo.abrir(31, motivo: MotivoReclamo.malaAplicacion, detalle: 'x'),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 422)
              .having(
                (x) => x.mensaje,
                'mensaje',
                'Pasó el plazo para reclamar este trabajo.',
              ),
        ),
      );
    });

    test('un 409 es «ya tiene reclamo»', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/31/reclamos',
        codigo: 409,
        cuerpo: {'message': 'El servicio ya tiene un reclamo.'},
      );
      await expectLater(
        repo.abrir(31, motivo: MotivoReclamo.malaAplicacion, detalle: 'x'),
        throwsA(
          isA<OperacionRechazada>().having((x) => x.codigo, 'codigo', 409),
        ),
      );
    });

    test('escribir y retirar van a sus rutas', () async {
      e.servidor.responder(
        'POST',
        '/api/reclamos/9/mensajes',
        codigo: 201,
        cuerpo: {'reclamo': _json()},
      );
      e.servidor.responder(
        'POST',
        '/api/reclamos/9/retirar',
        cuerpo: {'reclamo': _json(estado: 'retirada')},
      );
      await repo.escribir(9, '  Adjunto la hora  ');
      final r = await repo.retirar(9);
      expect(r.estado, EstadoReclamo.retirada);
      final cuerpo =
          e.servidor.de('POST', '/api/reclamos/9/mensajes').single.cuerpo!
              as Map;
      expect(cuerpo, {'texto': 'Adjunto la hora'});
    });

    test('una respuesta sin reclamo se rechaza con un mensaje', () async {
      e.servidor.responder('POST', '/api/reclamos/9/retirar', cuerpo: {});
      await expectLater(repo.retirar(9), throwsA(isA<OperacionRechazada>()));
    });
  });

  group('ReclamosDemo', () {
    test('abrir guarda el reclamo y un segundo da 409', () async {
      final demo = ReclamosDemo(
        latencia: Duration.zero,
        reloj: () => DateTime(2026, 12, 8),
      );
      expect(await demo.delTrabajo(5), isNull);
      final r = await demo.abrir(
        5,
        motivo: MotivoReclamo.malaAplicacion,
        detalle: ' Franjas sin cubrir ',
      );
      expect(r.detalle, 'Franjas sin cubrir');
      expect(r.respondeAntesDe, DateTime(2026, 12, 10));
      expect((await demo.delTrabajo(5))!.id, r.id);
      await expectLater(
        demo.abrir(5, motivo: MotivoReclamo.malaAplicacion, detalle: 'x'),
        throwsA(
          isA<OperacionRechazada>().having((x) => x.codigo, 'codigo', 409),
        ),
      );
    });

    test(
      'escribe como su lado y deja de admitir mensajes al retirar',
      () async {
        final demo = ReclamosDemo(
          lado: LadoReclamo.proveedor,
          latencia: Duration.zero,
        );
        final r = await demo.abrir(
          5,
          motivo: MotivoReclamo.cobroPendiente,
          detalle: 'No me pagaron',
        );
        final conMensaje = await demo.escribir(r.id, 'Hola');
        expect(conMensaje.mensajes.single.autor, AutorReclamo.proveedor);
        final retirado = await demo.retirar(r.id);
        expect(retirado.estado, EstadoReclamo.retirada);
        await expectLater(
          demo.escribir(r.id, 'Otro'),
          throwsA(isA<OperacionRechazada>()),
        );
      },
    );

    test('sin red falla con SinConexion y no guarda nada', () async {
      final demo = ReclamosDemo(latencia: Duration.zero)..sinRed = true;
      await expectLater(
        demo.abrir(5, motivo: MotivoReclamo.malaAplicacion, detalle: 'x'),
        throwsA(isA<SinConexion>()),
      );
      demo.sinRed = false;
      expect(await demo.delTrabajo(5), isNull);
    });
  });

  group('ReclamoCubit', () {
    late _Falso repo;
    late ReclamoCubit cubit;

    setUp(() {
      repo = _Falso();
      cubit = ReclamoCubit(repo, 31);
    });
    tearDown(() => cubit.close());

    test('empieza cargando', () {
      expect(cubit.state.cargando, isTrue);
      expect(cubit.state.sinReclamo, isFalse);
    });

    test('un trabajo sin reclamo deja abrirlo', () async {
      await cubit.cargar();
      expect(cubit.state.sinReclamo, isTrue);
      expect(cubit.state.reclamo, isNull);
    });

    test('un trabajo con reclamo lo muestra', () async {
      repo.existente = _reclamo();
      await cubit.cargar();
      expect(cubit.state.sinReclamo, isFalse);
      expect(cubit.state.reclamo!.id, 9);
    });

    test('sin red al cargar guarda la falla y se puede reintentar', () async {
      repo.falla = const SinConexion();
      await cubit.cargar();
      expect(cubit.state.falla, isA<SinConexion>());
      expect(cubit.state.sinReclamo, isFalse);
      repo.falla = null;
      await cubit.cargar();
      expect(cubit.state.falla, isNull);
      expect(cubit.state.sinReclamo, isTrue);
    });

    test('abrir envía motivo y detalle y deja el reclamo a la vista', () async {
      await cubit.cargar();
      final ok = await cubit.abrir(
        motivo: MotivoReclamo.equipoAusente,
        detalle: 'No llegó el dron',
      );
      expect(ok, isTrue);
      expect(repo.abiertos, [
        (31, MotivoReclamo.equipoAusente, 'No llegó el dron'),
      ]);
      expect(cubit.state.reclamo, isNotNull);
      expect(cubit.state.recienAbierto, isTrue);
      expect(cubit.state.ocupado, isFalse);
    });

    test('un 422 (plazo vencido) deja el formulario con el mensaje', () async {
      await cubit.cargar();
      repo.fallaAlAbrir = const OperacionRechazada(
        'Pasó el plazo para reclamar.',
        codigo: 422,
      );
      final ok = await cubit.abrir(
        motivo: MotivoReclamo.malaAplicacion,
        detalle: 'x',
      );
      expect(ok, isFalse);
      expect(cubit.state.sinReclamo, isTrue);
      expect(
        (cubit.state.fallaAccion! as OperacionRechazada).mensaje,
        'Pasó el plazo para reclamar.',
      );
      expect(cubit.state.ocupado, isFalse);
    });

    test('sin red al abrir no envía nada y deja reintentar', () async {
      await cubit.cargar();
      repo.fallaAlAbrir = const SinConexion();
      await cubit.abrir(motivo: MotivoReclamo.malaAplicacion, detalle: 'x');
      expect(cubit.state.fallaAccion, isA<SinConexion>());
      repo.fallaAlAbrir = null;
      final ok = await cubit.abrir(
        motivo: MotivoReclamo.malaAplicacion,
        detalle: 'x',
      );
      expect(ok, isTrue);
      expect(cubit.state.fallaAccion, isNull);
    });

    test('un 409 recarga el reclamo que ya existía', () async {
      await cubit.cargar();
      repo
        ..existente = _reclamo()
        ..fallaAlAbrir = const OperacionRechazada('Ya hay uno.', codigo: 409);
      await cubit.abrir(motivo: MotivoReclamo.malaAplicacion, detalle: 'x');
      expect(cubit.state.reclamo!.id, 9);
      expect(cubit.state.sinReclamo, isFalse);
    });

    test('escribir y retirar actualizan el reclamo', () async {
      repo.existente = _reclamo();
      await cubit.cargar();
      expect(await cubit.escribir('Más datos'), isTrue);
      expect(repo.mensajes, ['Más datos']);
      expect(await cubit.retirar(), isTrue);
      expect(repo.retirados, 1);
      expect(cubit.state.reclamo!.estado, EstadoReclamo.retirada);
    });

    test('escribir sin reclamo cargado no hace nada', () async {
      await cubit.cargar();
      expect(await cubit.escribir('Hola'), isFalse);
      expect(repo.mensajes, isEmpty);
    });

    test('un error al escribir deja el reclamo como estaba', () async {
      repo.existente = _reclamo();
      await cubit.cargar();
      repo.falla = const OperacionRechazada('Ya no admite mensajes.');
      expect(await cubit.escribir('Hola'), isFalse);
      expect(cubit.state.fallaAccion, isA<OperacionRechazada>());
      expect(cubit.state.reclamo!.estado, EstadoReclamo.abierta);
    });
  });
}
