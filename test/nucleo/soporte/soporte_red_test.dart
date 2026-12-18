// Tickets de soporte contra la API: el mapeo de `TicketDeSoporte` y de los
// límites de medios, las rutas y los cuerpos de cada llamada, y los rechazos
// del servidor. Los cuerpos reproducen los ejemplos de `docs/api/openapi.yaml`
// de `agroya-web` (ADR 0057).

import 'dart:typed_data';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/legal/data/legal_red.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/soporte/data/soporte_red.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, dynamic> _captura(int id) => {
  'id': id,
  'mime': 'image/jpeg',
  'peso': 120400,
  'url': '/api/soporte/adjuntos/$id/archivo',
  'url_miniatura': '/api/soporte/adjuntos/$id/archivo?variante=miniatura',
  'url_media': '/api/soporte/adjuntos/$id/archivo?variante=media',
};

Map<String, dynamic> _ticket({
  int id = 14,
  String estado = 'respondido',
  bool conHilo = true,
}) => {
  'id': id,
  'categoria': 'problema_tecnico',
  'asunto': 'No me carga el mapa',
  'detalle': 'Desde ayer el mapa se queda en blanco.',
  'app': 'cliente',
  'version_app': '1.4.2',
  'solicitud_id': 31,
  'estado': estado,
  'creado_en': '2026-12-05T14:00:00-04:00',
  'actualizado_en': '2026-12-06T09:30:00-04:00',
  'cerrado_en': estado == 'cerrado' ? '2026-12-06T10:00:00-04:00' : null,
  'cerrado_por': estado == 'cerrado' ? 'cliente' : null,
  'reabrible_hasta': estado == 'cerrado' ? '2026-12-20T10:00:00-04:00' : null,
  if (conHilo) ...{
    'capturas': [_captura(3)],
    'mensajes': [
      {
        'id': 1,
        'autor': 'soporte',
        'texto': 'Actualiza la app y cuéntanos.',
        'capturas': <Object>[],
        'creado_en': '2026-12-06T09:30:00-04:00',
      },
      {
        'id': 2,
        'autor': 'cliente',
        'texto': 'Ya actualicé.',
        'capturas': [_captura(4)],
        'creado_en': '2026-12-06T11:00:00-04:00',
      },
    ],
  },
};

void main() {
  late EntornoRed red;
  late SoporteRed soporte;
  setUp(() {
    red = EntornoRed();
    soporte = SoporteRed(MarketplaceHttp(red.api));
  });

  group('mapeo del ticket', () {
    test('un ticket viejo con categoría reclamo se sigue leyendo', () {
      expect(CategoriaTicket.desde('reclamo'), CategoriaTicket.reclamo);
      expect(
        CategoriaTicket.seleccionables,
        isNot(contains(CategoriaTicket.reclamo)),
      );
      expect(CategoriaTicket.seleccionables, hasLength(4));
    });

    test('lee el detalle con su hilo, el autor y las capturas', () {
      final t = MapeoSoporte.ticket(_ticket())!;
      expect(t.id, 14);
      expect(t.categoria, CategoriaTicket.problemaTecnico);
      expect(t.estado, EstadoTicket.respondido);
      expect(t.app, 'cliente');
      expect(t.versionApp, '1.4.2');
      expect(t.solicitudId, 31);
      expect(t.capturas.single.urlMiniatura, contains('variante=miniatura'));
      expect(t.mensajes.map((m) => m.autor), [
        AutorTicket.soporte,
        AutorTicket.cliente,
      ]);
      expect(t.mensajes.first.autor.esSoporte, isTrue);
      expect(t.mensajes.last.capturas.single.id, 4);
      expect(t.cerrado, isFalse);
    });

    test('la lista trae el resumen sin hilo ni capturas', () {
      final t = MapeoSoporte.ticket(_ticket(conHilo: false))!;
      expect(t.mensajes, isEmpty);
      expect(t.capturas, isEmpty);
    });

    test('un cerrado dice hasta cuándo se puede reabrir', () {
      final t = MapeoSoporte.ticket(_ticket(estado: 'cerrado'))!;
      expect(t.cerrado, isTrue);
      expect(t.cerradoPor, 'cliente');
      expect(t.puedeReabrir(DateTime.parse('2026-12-10T00:00:00-04:00')), true);
      expect(
        t.puedeReabrir(DateTime.parse('2026-12-21T00:00:00-04:00')),
        isFalse,
      );
    });

    test('un ticket abierto nunca se puede reabrir', () {
      final t = MapeoSoporte.ticket(_ticket(estado: 'abierto'))!;
      expect(t.puedeReabrir(DateTime(2026, 12, 7)), isFalse);
    });

    test('un cuerpo sin id o sin fecha no es un ticket', () {
      expect(MapeoSoporte.ticket(null), isNull);
      expect(MapeoSoporte.ticket({'asunto': 'x'}), isNull);
    });

    test('los límites salen de soporte_ticket y del peso máximo', () {
      final l = MapeoSoporte.limites({
        'por_subida': 10,
        'por_entidad': {'soporte_ticket': 4},
        'peso_maximo_kb': 250,
      });
      expect(l.maximo, 4);
      expect(l.pesoMaximoKb, 250);
    });

    test('sin soporte_ticket usa los de reserva', () {
      final l = MapeoSoporte.limites({'por_entidad': <String, Object>{}});
      expect(l.maximo, 5);
      expect(l.pesoMaximoKb, 300);
    });
  });

  group('contacto de soporte en /api/legal/vigentes', () {
    Map<String, dynamic> vigentes(Object? contacto) => {
      'terminos': {
        'version': '2026-3',
        'url': 'https://agroya.test/terminos',
        'vigente_desde': '2026-11-30',
      },
      'privacidad': {'version': '2026-3', 'url': 'https://agroya.test/p'},
      'edad_minima': 18,
      'contacto': contacto,
    };

    test('lee los canales y deja nulo el que no está configurado', () {
      final v = MapeoLegal.vigentes(
        vigentes({'correo': 'soporte@agroya.test', 'telefono': null}),
      )!;
      expect(v.contacto.correo, 'soporte@agroya.test');
      expect(v.contacto.telefono, isNull);
      expect(v.contacto.vacio, isFalse);
    });

    test('sin contacto queda vacío', () {
      expect(MapeoLegal.vigentes(vigentes(null))!.contacto.vacio, isTrue);
    });
  });

  group('SoporteRed', () {
    test('lista pide la página y el estado, y mapea la página', () async {
      red.servidor.responder(
        'GET',
        '/api/soporte/tickets',
        cuerpo: {
          'tickets': [_ticket(conHilo: false)],
          'pagina': 2,
          'paginas': 3,
          'total': 25,
        },
      );
      final p = await soporte.listar(
        estado: EstadoTicket.enAtencion,
        pagina: 2,
      );
      final q = red.servidor.de('GET', '/api/soporte/tickets').single.query;
      expect(q, {'estado': 'en_atencion', 'page': 2});
      expect(p.tickets.single.id, 14);
      expect(p.pagina, 2);
      expect(p.hayMas, isTrue);
      expect(p.total, 25);
    });

    test('lista sin filtro no manda estado', () async {
      red.servidor.responder(
        'GET',
        '/api/soporte/tickets',
        cuerpo: {'tickets': <Object>[], 'pagina': 1, 'paginas': 1, 'total': 0},
      );
      final p = await soporte.listar();
      expect(red.servidor.de('GET', '/api/soporte/tickets').single.query, {
        'page': 1,
      });
      expect(p.tickets, isEmpty);
      expect(p.hayMas, isFalse);
    });

    test('ver pide el ticket por id', () async {
      red.servidor.responder(
        'GET',
        '/api/soporte/tickets/14',
        cuerpo: {'ticket': _ticket()},
      );
      final t = await soporte.ver(14);
      expect(t.mensajes, hasLength(2));
    });

    test('abrir sin capturas envía JSON con la app y la versión', () async {
      red.servidor.responder(
        'POST',
        '/api/soporte/tickets',
        codigo: 201,
        cuerpo: {'ticket': _ticket(estado: 'abierto', conHilo: false)},
      );
      final t = await soporte.abrir(
        const NuevoTicket(
          categoria: CategoriaTicket.problemaTecnico,
          asunto: '  No me carga el mapa ',
          detalle: 'Desde ayer el mapa se queda en blanco.',
          app: 'operador',
          versionApp: '1.4.2',
        ),
      );
      final cuerpo =
          red.servidor.de('POST', '/api/soporte/tickets').single.cuerpo! as Map;
      expect(cuerpo, {
        'categoria': 'problema_tecnico',
        'asunto': 'No me carga el mapa',
        'detalle': 'Desde ayer el mapa se queda en blanco.',
        'app': 'operador',
        'version_app': '1.4.2',
      });
      expect(t.estado, EstadoTicket.abierto);
    });

    test('abrir con capturas envía multipart con capturas[]', () async {
      red.servidor.responder(
        'POST',
        '/api/soporte/tickets',
        codigo: 201,
        cuerpo: {'ticket': _ticket(estado: 'abierto')},
      );
      await soporte.abrir(
        NuevoTicket(
          categoria: CategoriaTicket.consulta,
          asunto: 'Una duda',
          detalle: 'Cómo cambio mi teléfono',
          app: 'cliente',
          solicitudId: 31,
          capturas: [Uint8List(10), Uint8List(20)],
        ),
      );
      final cuerpo =
          red.servidor.de('POST', '/api/soporte/tickets').single.cuerpo!
              as FormData;
      expect(cuerpo.files.map((f) => f.key), ['capturas[]', 'capturas[]']);
      final campos = {for (final f in cuerpo.fields) f.key: f.value};
      expect(campos['categoria'], 'consulta');
      expect(campos['solicitud_id'], '31');
      expect(campos.containsKey('version_app'), isFalse);
    });

    test('responder envía el texto trimmeado', () async {
      red.servidor.responder(
        'POST',
        '/api/soporte/tickets/14/mensajes',
        codigo: 201,
        cuerpo: {'ticket': _ticket(estado: 'en_atencion')},
      );
      final t = await soporte.responder(14, texto: ' Ya actualicé ');
      expect(
        red.servidor
            .de('POST', '/api/soporte/tickets/14/mensajes')
            .single
            .cuerpo,
        {'texto': 'Ya actualicé'},
      );
      expect(t.estado, EstadoTicket.enAtencion);
    });

    test('cerrar y reabrir llaman a su ruta', () async {
      red.servidor.responder(
        'POST',
        '/api/soporte/tickets/14/cerrar',
        cuerpo: {'ticket': _ticket(estado: 'cerrado')},
      );
      red.servidor.responder(
        'POST',
        '/api/soporte/tickets/14/reabrir',
        cuerpo: {'ticket': _ticket(estado: 'abierto')},
      );
      expect((await soporte.cerrar(14)).cerrado, isTrue);
      expect((await soporte.reabrir(14)).estado, EstadoTicket.abierto);
    });

    test('un 409 del servidor llega con su mensaje', () async {
      red.servidor.responder(
        'POST',
        '/api/soporte/tickets/14/mensajes',
        codigo: 409,
        cuerpo: {'message': 'El ticket está cerrado.'},
      );
      await expectLater(
        soporte.responder(14, texto: 'hola'),
        throwsA(
          isA<OperacionRechazada>()
              .having((e) => e.codigo, 'codigo', 409)
              .having((e) => e.mensaje, 'mensaje', 'El ticket está cerrado.'),
        ),
      );
    });

    test('un 422 de plazo vencido al reabrir llega con su mensaje', () async {
      red.servidor.responder(
        'POST',
        '/api/soporte/tickets/14/reabrir',
        codigo: 422,
        cuerpo: {'message': 'Pasó el plazo para reabrirlo.'},
      );
      await expectLater(
        soporte.reabrir(14),
        throwsA(
          isA<OperacionRechazada>().having(
            (e) => e.mensaje,
            'mensaje',
            'Pasó el plazo para reabrirlo.',
          ),
        ),
      );
    });

    test('un 429 trae el código para decir el tope', () async {
      red.servidor.responder(
        'POST',
        '/api/soporte/tickets',
        codigo: 429,
        cuerpo: {'message': 'Too Many Attempts.'},
      );
      await expectLater(
        soporte.abrir(
          const NuevoTicket(
            categoria: CategoriaTicket.queja,
            asunto: 'a',
            detalle: 'detalle largo',
            app: 'cliente',
          ),
        ),
        throwsA(
          isA<OperacionRechazada>().having((e) => e.codigo, 'codigo', 429),
        ),
      );
    });

    test('sin red lanza SinConexion y no deja nada pendiente', () async {
      red.servidor.sinRed = true;
      await expectLater(soporte.listar(), throwsA(isA<SinConexion>()));
      await expectLater(
        soporte.responder(14, texto: 'hola'),
        throwsA(isA<SinConexion>()),
      );
      expect(red.servidor.peticiones, isEmpty);
    });

    test('limites lee soporte_ticket de /api/medios/limites', () async {
      red.servidor.responder(
        'GET',
        '/api/medios/limites',
        cuerpo: {
          'por_subida': 10,
          'por_entidad': {'soporte_ticket': 5},
          'peso_maximo_kb': 300,
          'formatos_imagen': ['jpg', 'png'],
        },
      );
      final l = await soporte.limites();
      expect(l.maximo, 5);
      expect(l.pesoMaximoKb, 300);
    });

    test('limites con el servidor caído usa los de reserva', () async {
      red.servidor.sinRed = true;
      final l = await soporte.limites();
      expect(l.maximo, 5);
    });
  });
}
