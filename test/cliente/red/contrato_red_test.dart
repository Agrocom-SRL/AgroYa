// Contrato del cliente en línea: «Trabajo terminado» y «Rescindir contrato»
// contra la API, el mapeo de la rescisión y la nota del precio.

import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_red.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dobles_red.dart';

EntornoRed _entorno() {
  final red = EntornoRed();
  red.servidor
    ..responder(
      'GET',
      '/api/solicitudes',
      cuerpo: {
        'solicitudes': [
          solicitudJson(id: 7, estado: 'en_ejecucion'),
          {
            ...solicitudJson(id: 8, estado: 'cancelada'),
            'rescindida_por': 'proveedor',
            'motivo_rescision': 'Se dañó el dron y no hay repuesto',
            'rescindida_en': '2026-11-28T10:00:00+00:00',
          },
        ],
        'pagina': 1,
        'paginas': 1,
        'total': 2,
      },
    )
    ..responder(
      'GET',
      '/api/ofertas/14',
      cuerpo: {
        'oferta': {
          'id': 14,
          'proveedor': {
            'nombre': 'Marcelo Roca',
            'telefono': '+591 71234567',
            'dron': {'marca': 'DJI', 'modelo': 'Agras T50'},
          },
        },
      },
    )
    ..responder(
      'GET',
      '/api/solicitudes/8/calificaciones',
      cuerpo: {
        'sujetos': [
          {
            'tipo': 'proveedor',
            'calificacion': {'estrellas': 3},
          },
        ],
      },
    );
  return red;
}

void main() {
  group('SolicitudesRed finalizar', () {
    test('POST sin cuerpo y vuelve a leer las solicitudes', () async {
      final red = _entorno();
      red.servidor.responder(
        'POST',
        '/api/solicitudes/7/finalizar',
        cuerpo: {'solicitud': solicitudJson(id: 7, estado: 'finalizada')},
      );
      final repo = SolicitudesRed(red.http, red.fuente);
      final antes = red.servidor.de('GET', '/api/solicitudes').length;
      await repo.finalizar('7');
      final envio = red.servidor
          .de('POST', '/api/solicitudes/7/finalizar')
          .single;
      expect(envio.cuerpo, isNull);
      expect(red.servidor.de('GET', '/api/solicitudes').length, antes + 1);
    });

    test('un 409 estado_no_permite_finalizar queda identificable', () async {
      final red = _entorno();
      red.servidor.responder(
        'POST',
        '/api/solicitudes/7/finalizar',
        codigo: 409,
        cuerpo: {
          'codigo': 'estado_no_permite_finalizar',
          'message': 'Ya no se puede finalizar.',
        },
      );
      final repo = SolicitudesRed(red.http, red.fuente);
      await expectLater(
        repo.finalizar('7'),
        throwsA(
          isA<OperacionRechazada>()
              .having((e) => e.codigo, 'codigo', 409)
              .having((e) => e.motivo, 'motivo', 'estado_no_permite_finalizar'),
        ),
      );
    });

    test('un 403 se explica y sin red lanza SinConexion', () async {
      final red = _entorno();
      red.servidor.responder(
        'POST',
        '/api/solicitudes/7/finalizar',
        codigo: 403,
      );
      final repo = SolicitudesRed(red.http, red.fuente);
      await expectLater(
        repo.finalizar('7'),
        throwsA(
          isA<OperacionRechazada>().having((e) => e.codigo, 'codigo', 403),
        ),
      );
      red.servidor.sinRed = true;
      await expectLater(repo.finalizar('7'), throwsA(isA<SinConexion>()));
    });
  });

  group('SolicitudesRed rescindir', () {
    test('manda el motivo recortado y vuelve a leer', () async {
      final red = _entorno();
      red.servidor.responder(
        'POST',
        '/api/solicitudes/7/rescindir',
        cuerpo: {'solicitud': solicitudJson(id: 7, estado: 'cancelada')},
      );
      final repo = SolicitudesRed(red.http, red.fuente);
      await repo.rescindir('7', '  No llegó el día acordado  ');
      final envio = red.servidor
          .de('POST', '/api/solicitudes/7/rescindir')
          .single;
      expect((envio.cuerpo! as Map)['motivo'], 'No llegó el día acordado');
    });

    test('un 409 y un 422 llegan como rechazo con su explicación', () async {
      final red = _entorno();
      red.servidor
        ..responder(
          'POST',
          '/api/solicitudes/7/rescindir',
          codigo: 409,
          cuerpo: {'codigo': 'estado_no_permite_rescindir'},
        )
        ..responder(
          'POST',
          '/api/solicitudes/8/rescindir',
          codigo: 422,
          cuerpo: {'message': 'El motivo debe tener al menos 10 caracteres.'},
        );
      final repo = SolicitudesRed(red.http, red.fuente);
      await expectLater(
        repo.rescindir('7', 'Motivo suficiente'),
        throwsA(
          isA<OperacionRechazada>().having(
            (e) => e.motivo,
            'motivo',
            'estado_no_permite_rescindir',
          ),
        ),
      );
      await expectLater(
        repo.rescindir('8', 'corto'),
        throwsA(
          isA<OperacionRechazada>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('al menos 10'),
          ),
        ),
      );
    });
  });

  group('SolicitudesRed cambiar el precio con nota', () {
    test('envía justificacion_precio recortada y la omite si no hay', () async {
      final red = _entorno();
      red.servidor.responder(
        'POST',
        '/api/solicitudes/7/precio',
        cuerpo: {'solicitud': solicitudJson(id: 7, estado: 'abierta')},
      );
      final repo = SolicitudesRed(red.http, red.fuente);
      await repo.cambiarPrecio(
        '7',
        Decimal.parse('130'),
        justificacion: '  Es un lote de fácil acceso  ',
      );
      await repo.cambiarPrecio('7', Decimal.parse('131'));
      final envios = red.servidor.de('POST', '/api/solicitudes/7/precio');
      final primero = envios.first.cuerpo! as Map;
      final segundo = envios.last.cuerpo! as Map;
      expect(primero['precio_ha_propuesto'], '130');
      expect(primero['justificacion_precio'], 'Es un lote de fácil acceso');
      expect(segundo.containsKey('justificacion_precio'), isFalse);
    });
  });

  group('Mapeo de la rescisión', () {
    test('lee quién rescindió, el motivo y la fecha', () {
      final s = MapeoSolicitud.solicitud({
        ...solicitudJson(id: 8, estado: 'cancelada'),
        'rescindida_por': 'cliente',
        'motivo_rescision': 'Cambió el plan de siembra',
        'rescindida_en': '2026-11-28T10:00:00+00:00',
        'calificacion': {
          'puede_calificar': true,
          'vence_en': '2026-12-05T10:00:00+00:00',
          'ya_califico': false,
        },
      });
      expect(s.estado, EstadoSolicitud.cancelada);
      expect(s.rescindidaPor, RescindidaPor.cliente);
      expect(s.motivoRescision, 'Cambió el plan de siembra');
      expect(s.rescindidaEn, isNotNull);
      expect(s.rescindida, isTrue);
      expect(s.calificacion.puedeCalificar, isTrue);
      expect(s.calificacion.venceEn, isNotNull);
      expect(s.calificacion.yaCalifico, isFalse);
    });

    test('una cancelación común no es rescisión ni se califica', () {
      final s = MapeoSolicitud.solicitud(
        solicitudJson(id: 8, estado: 'cancelada'),
      );
      expect(s.rescindidaPor, isNull);
      expect(s.rescindida, isFalse);
      expect(s.calificacion.puedeCalificar, isFalse);
    });

    test('el monto acordado es hectáreas × precio, en decimal exacto', () {
      final s = MapeoSolicitud.solicitud(solicitudJson(id: 7));
      expect(s.montoAcordado, Decimal.parse('7440'));
    });

    test('la calificación sale del bloque del servidor, no del estado', () {
      final conBloque = MapeoSolicitud.solicitud({
        ...solicitudJson(id: 7, estado: 'finalizada'),
        'calificacion': {
          'puede_calificar': false,
          'vence_en': null,
          'ya_califico': true,
        },
      });
      expect(conBloque.calificacion.puedeCalificar, isFalse);
      expect(conBloque.calificacion.yaCalifico, isTrue);
      expect(conBloque.calificacion.venceEn, isNull);
      // Servidor viejo: sin bloque no se ofrece calificar, aunque termine.
      final sinBloque = MapeoSolicitud.solicitud(
        solicitudJson(id: 7, estado: 'finalizada'),
      );
      expect(sinBloque.calificacion.puedeCalificar, isFalse);
      expect(sinBloque.calificacion.yaCalifico, isFalse);
    });

    test('la lista trae operador, dron, contacto y la calificación del '
        'contrato rescindido', () async {
      final red = _entorno();
      final lista = await red.fuente.cargar();
      final rescindida = lista.firstWhere((s) => s.id == '8');
      expect(rescindida.rescindidaPor, RescindidaPor.proveedor);
      expect(rescindida.puntajeDelCliente, 3);
      expect(rescindida.nombreProveedor, 'Marcelo Roca');
      expect(rescindida.telefonoProveedor, '+591 71234567');
      expect(rescindida.dronProveedor, 'DJI Agras T50');
    });
  });
}
