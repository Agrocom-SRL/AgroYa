// Reportar y bloquear en el chat: el mapeo del contrato (con y sin los campos
// nuevos), las llamadas a la API (rutas, cuerpos y rechazos), la demo y los
// cubits. Los cuerpos reproducen los ejemplos de `docs/api/openapi.yaml` de
// `agroya-web`.

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/moderacion/data/moderacion_demo.dart';
import 'package:agroya/nucleo/moderacion/data/moderacion_red.dart';
import 'package:agroya/nucleo/moderacion/domain/moderacion.dart';
import 'package:agroya/nucleo/moderacion/presentation/bloqueos_cubit.dart';
import 'package:agroya/nucleo/moderacion/presentation/moderacion_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, dynamic> _bloqueo({int id = 4, bool deshecho = false}) => {
  'bloqueo': {
    'id': id,
    'solicitud_id': 31,
    'contraparte': 'AgroFumiga SRL',
    'bloqueado_en': '2026-12-08T10:00:00-04:00',
    'desbloqueado_en': deshecho ? '2026-12-09T10:00:00-04:00' : null,
  },
};

Map<String, dynamic> _reporte() => {
  'reporte': {
    'id': 12,
    'solicitud_id': 31,
    'objeto': 'mensaje',
    'mensaje_id': 77,
    'motivo': 'acoso_o_insultos',
    'detalle': null,
    'estado': 'abierto',
    'creado_en': '2026-12-08T10:00:00-04:00',
  },
};

Map<String, dynamic> _rechazo(String codigo) => {
  'message': 'No se puede.',
  'codigo': codigo,
  'errors': <String, dynamic>{},
};

void main() {
  group('EstadoModeracionChat.deJson', () {
    test('lee los campos nuevos de la lista de mensajes', () {
      final e = EstadoModeracionChat.deJson({
        'cerrado_por_bloqueo': true,
        'bloqueaste': true,
        'bloqueo_id': 4,
        'puede_bloquear': false,
        'puede_reportar': true,
      });
      expect(e.cerradoPorBloqueo, isTrue);
      expect(e.bloqueaste, isTrue);
      expect(e.bloqueoId, 4);
      expect(e.puedeBloquear, isFalse);
      expect(e.puedeReportar, isTrue);
      expect(e.puedeDesbloquear, isTrue);
    });

    test('sin los campos nuevos todo vale falso', () {
      final e = EstadoModeracionChat.deJson({'solo_lectura': false});
      expect(e.cerradoPorBloqueo, isFalse);
      expect(e.bloqueaste, isFalse);
      expect(e.bloqueoId, isNull);
      expect(e.puedeBloquear, isFalse);
      expect(e.puedeReportar, isFalse);
      expect(e.puedeDesbloquear, isFalse);
    });

    test('no ofrece desbloquear un bloqueo ajeno', () {
      final e = EstadoModeracionChat.deJson({
        'cerrado_por_bloqueo': true,
        'bloqueaste': false,
      });
      expect(e.puedeDesbloquear, isFalse);
    });
  });

  group('ModeracionRed', () {
    late EntornoRed e;
    late ModeracionRed repo;

    setUp(() {
      e = EntornoRed();
      repo = ModeracionRed(MarketplaceHttp(e.api));
    });

    test('reportarMensaje manda motivo, detalle y consentimiento', () async {
      e.servidor.responder(
        'POST',
        '/api/mensajes/77/reportar',
        codigo: 201,
        cuerpo: _reporte(),
      );
      await repo.reportarMensaje(
        77,
        motivo: MotivoReporte.acosoOInsultos,
        detalle: '  Me insultó  ',
        consentimiento: true,
      );
      final p = e.servidor.de('POST', '/api/mensajes/77/reportar').single;
      expect(p.cuerpo, {
        'motivo': 'acoso_o_insultos',
        'detalle': 'Me insultó',
        'consentimiento': true,
      });
    });

    test('un detalle vacío no viaja; 200 (ya abierto) no es error', () async {
      e.servidor.responder(
        'POST',
        '/api/mensajes/77/reportar',
        cuerpo: _reporte(),
      );
      await repo.reportarMensaje(
        77,
        motivo: MotivoReporte.otro,
        detalle: '   ',
        consentimiento: true,
      );
      final p = e.servidor.de('POST', '/api/mensajes/77/reportar').single;
      expect(p.cuerpo, {'motivo': 'otro', 'consentimiento': true});
    });

    test('reportarConversacion usa la ruta de la solicitud', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/31/chat/reportar',
        codigo: 201,
        cuerpo: _reporte(),
      );
      await repo.reportarConversacion(
        31,
        motivo: MotivoReporte.amenazas,
        consentimiento: true,
      );
      final p = e.servidor
          .de('POST', '/api/solicitudes/31/chat/reportar')
          .single;
      expect(p.cuerpo, {'motivo': 'amenazas', 'consentimiento': true});
    });

    test('los 422 llegan con su código de negocio', () async {
      for (final codigo in [
        'mensaje_no_reportable',
        'consentimiento_requerido',
        'motivo_de_reporte_invalido',
      ]) {
        e.servidor.responder(
          'POST',
          '/api/mensajes/77/reportar',
          codigo: 422,
          cuerpo: _rechazo(codigo),
        );
        await expectLater(
          repo.reportarMensaje(
            77,
            motivo: MotivoReporte.otro,
            consentimiento: true,
          ),
          throwsA(
            isA<OperacionRechazada>()
                .having((r) => r.codigo, 'codigo', 422)
                .having((r) => r.motivo, 'motivo', codigo),
          ),
        );
      }
    });

    test('bloquear devuelve el bloqueo (201 y 200)', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/31/bloquear',
        codigo: 201,
        cuerpo: _bloqueo(),
      );
      final b = await repo.bloquear(31);
      expect(b.id, 4);
      expect(b.solicitudId, 31);
      expect(b.contraparte, 'AgroFumiga SRL');
      expect(b.desbloqueadoEn, isNull);
      e.servidor.responder(
        'POST',
        '/api/solicitudes/31/bloquear',
        cuerpo: _bloqueo(),
      );
      expect((await repo.bloquear(31)).id, 4);
    });

    test('bloqueos lee la lista; sin elementos válidos queda vacía', () async {
      e.servidor.responder(
        'GET',
        '/api/bloqueos',
        cuerpo: {
          'bloqueos': [
            (_bloqueo()['bloqueo'] as Map),
            {'id': 'raro'},
          ],
        },
      );
      final lista = await repo.bloqueos();
      expect(lista.map((b) => b.id), [4]);
      e.servidor.responder('GET', '/api/bloqueos', cuerpo: {'bloqueos': []});
      expect(await repo.bloqueos(), isEmpty);
    });

    test('desbloquear trae el bloqueo deshecho', () async {
      e.servidor.responder(
        'POST',
        '/api/bloqueos/4/desbloquear',
        cuerpo: _bloqueo(deshecho: true),
      );
      final b = await repo.desbloquear(4);
      expect(b.desbloqueadoEn, isNotNull);
    });

    test('sin red lanza SinConexion y 404/429 llegan con su código', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/31/bloquear',
        codigo: 404,
        cuerpo: {'message': 'No'},
      );
      await expectLater(
        repo.bloquear(31),
        throwsA(isA<OperacionRechazada>().having((r) => r.codigo, 'c', 404)),
      );
      e.servidor.responder(
        'POST',
        '/api/solicitudes/31/bloquear',
        codigo: 429,
        cuerpo: {'message': 'Too many'},
      );
      await expectLater(
        repo.bloquear(31),
        throwsA(isA<OperacionRechazada>().having((r) => r.codigo, 'c', 429)),
      );
      e.servidor.sinRed = true;
      await expectLater(repo.bloquear(31), throwsA(isA<SinConexion>()));
      await expectLater(repo.bloqueos(), throwsA(isA<SinConexion>()));
    });
  });

  group('resultadoDeFalla', () {
    OperacionRechazada r(int codigo, [String? motivo]) =>
        OperacionRechazada('x', codigo: codigo, motivo: motivo);

    test('traduce cada rechazo del servidor', () {
      expect(
        resultadoDeFalla(const SinConexion()),
        ResultadoModeracion.sinConexion,
      );
      expect(
        resultadoDeFalla(r(409, 'chat_cerrado')),
        ResultadoModeracion.chatCerrado,
      );
      expect(
        resultadoDeFalla(r(422, 'mensaje_no_reportable')),
        ResultadoModeracion.mensajeNoReportable,
      );
      expect(
        resultadoDeFalla(r(422, 'consentimiento_requerido')),
        ResultadoModeracion.consentimientoRequerido,
      );
      expect(
        resultadoDeFalla(r(422, 'motivo_de_reporte_invalido')),
        ResultadoModeracion.motivoInvalido,
      );
      expect(resultadoDeFalla(r(429)), ResultadoModeracion.limite);
      expect(resultadoDeFalla(r(404)), ResultadoModeracion.noEncontrado);
      expect(resultadoDeFalla(r(500)), ResultadoModeracion.otro);
      expect(resultadoDeFalla(StateError('x')), ResultadoModeracion.otro);
    });
  });

  group('ModeracionChatCubit', () {
    late ModeracionDemo demo;
    late ModeracionChatCubit cubit;

    setUp(() {
      demo = ModeracionDemo(latencia: Duration.zero);
      cubit = ModeracionChatCubit(demo, 31);
    });
    tearDown(() => cubit.close());

    test('reporta un mensaje y la conversación', () async {
      expect(
        await cubit.reportarMensaje(
          77,
          motivo: MotivoReporte.otro,
          consentimiento: true,
        ),
        ResultadoModeracion.ok,
      );
      expect(
        await cubit.reportarConversacion(
          motivo: MotivoReporte.otro,
          consentimiento: true,
        ),
        ResultadoModeracion.ok,
      );
      expect(demo.reportes, ['mensaje:77', 'conversacion:31']);
      expect(cubit.state.ocupado, isFalse);
    });

    test('bloquea y desbloquea', () async {
      expect(await cubit.bloquear(), ResultadoModeracion.ok);
      final id = (await demo.bloqueos()).single.id;
      expect(await cubit.desbloquear(id), ResultadoModeracion.ok);
      expect(await demo.bloqueos(), isEmpty);
    });

    test('sin red y 404 devuelven su resultado y sueltan el candado', () async {
      demo.sinRed = true;
      expect(await cubit.bloquear(), ResultadoModeracion.sinConexion);
      demo.sinRed = false;
      expect(await cubit.desbloquear(999), ResultadoModeracion.noEncontrado);
      expect(cubit.state.ocupado, isFalse);
    });

    test('mientras hay una operación no acepta otra', () async {
      final primera = cubit.bloquear();
      expect(cubit.state.ocupado, isTrue);
      expect(await cubit.bloquear(), ResultadoModeracion.otro);
      expect(await primera, ResultadoModeracion.ok);
    });
  });

  group('BloqueosCubit', () {
    late ModeracionDemo demo;

    setUp(() => demo = ModeracionDemo(latencia: Duration.zero));

    test('carga la lista y desbloquear quita el elemento', () async {
      final a = await demo.bloquear(1);
      await demo.bloquear(2);
      final cubit = BloqueosCubit(demo);
      await cubit.cargar();
      expect(cubit.state.fase, FaseBloqueos.lista);
      expect(cubit.state.bloqueos, hasLength(2));
      expect(await cubit.desbloquear(a.id), ResultadoModeracion.ok);
      expect(cubit.state.bloqueos.map((b) => b.solicitudId), [2]);
      await cubit.close();
    });

    test('sin red la carga queda en error con sinConexion', () async {
      demo.sinRed = true;
      final cubit = BloqueosCubit(demo);
      await cubit.cargar();
      expect(cubit.state.fase, FaseBloqueos.error);
      expect(cubit.state.sinConexion, isTrue);
      demo.sinRed = false;
      await cubit.cargar();
      expect(cubit.state.fase, FaseBloqueos.lista);
      expect(cubit.state.bloqueos, isEmpty);
      await cubit.close();
    });

    test('si desbloquear falla sin red conserva el bloqueo y avisa', () async {
      final b = await demo.bloquear(1);
      final cubit = BloqueosCubit(demo);
      await cubit.cargar();
      demo.sinRed = true;
      expect(await cubit.desbloquear(b.id), ResultadoModeracion.sinConexion);
      expect(cubit.state.bloqueos, hasLength(1));
      expect(cubit.state.fallaAccion, ResultadoModeracion.sinConexion);
      expect(cubit.state.desbloqueando, isNull);
      await cubit.close();
    });
  });
}
