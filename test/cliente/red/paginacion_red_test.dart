// Paginación por cursor de las listas: cada repositorio pide `cursor` y
// `limite`, devuelve la página con su `siguiente_cursor` y, si la API no lo
// trae, la trata como página única.

import 'package:agrocom_field/cliente/contactos/data/contactos_red.dart';
import 'package:agrocom_field/cliente/ofertas/data/ofertas_red.dart';
import 'package:agrocom_field/cliente/propiedades/data/propiedades_red.dart';
import 'package:agrocom_field/cliente/seguimiento/data/seguimiento_red.dart';
import 'package:agrocom_field/cliente/solicitudes/data/solicitudes_red.dart';
import 'package:agrocom_field/nucleo/api/marketplace_http.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/negociacion/data/negociacion_red.dart';
import 'package:agrocom_field/nucleo/notificaciones/domain/aviso.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dobles_red.dart';

void main() {
  group('propiedades', () {
    PropiedadesRed repo(EntornoRed red) =>
        PropiedadesRed(red.api, red.http, red.fuente);

    test('pide con limite y devuelve el siguiente_cursor', () async {
      final red = EntornoRed();
      red.servidor
        ..responder('GET', '/api/zonas', cuerpo: zonasJson)
        ..responder(
          'GET',
          '/api/terrenos',
          cuerpo: {
            'terrenos': [terrenoJson(id: 1), terrenoJson(id: 2)],
            'siguiente_cursor': 'abc',
          },
        );
      final p = await repo(red).propiedades(desde: 'xyz');
      expect(p.items, hasLength(2));
      expect(p.siguiente, 'abc');
      expect(p.hayMas, isTrue);
      expect(red.servidor.de('GET', '/api/terrenos').single.query, {
        'cursor': 'xyz',
        'limite': 20,
      });
    });

    test('sin siguiente_cursor es página única', () async {
      final red = EntornoRed();
      red.servidor
        ..responder('GET', '/api/zonas', cuerpo: zonasJson)
        ..responder(
          'GET',
          '/api/terrenos',
          cuerpo: {
            'terrenos': [terrenoJson(id: 1)],
          },
        );
      final p = await repo(red).propiedades();
      expect(p.items, hasLength(1));
      expect(p.siguiente, isNull);
      expect(p.hayMas, isFalse);
    });
  });

  group('ofertas recibidas', () {
    test(
      'la página trae el cursor y el listado completo las recorre',
      () async {
        final red = EntornoRed();
        red.servidor.responder(
          'GET',
          '/api/solicitudes/5/ofertas',
          secuencia: [
            {
              'ofertas': [ofertaJson(id: 1, solicitudId: 5)],
              'siguiente_cursor': 'c2',
            },
            {
              'ofertas': [ofertaJson(id: 2, solicitudId: 5)],
              'siguiente_cursor': null,
            },
          ],
        );
        final repo = OfertasRed(red.http, red.fuente);
        final todas = await repo.deLaSolicitud('5');
        expect(todas.map((o) => o.id), ['1', '2']);
        final pedidos = red.servidor.de('GET', '/api/solicitudes/5/ofertas');
        expect(pedidos.map((p) => p.query['cursor']), [null, 'c2']);
        expect(pedidos.every((p) => p.query['limite'] == 20), isTrue);
      },
    );

    test('sin siguiente_cursor es página única', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'GET',
        '/api/solicitudes/5/ofertas',
        cuerpo: {
          'ofertas': [ofertaJson(id: 1, solicitudId: 5)],
        },
      );
      final p = await OfertasRed(red.http, red.fuente).pagina('5');
      expect(p.items, hasLength(1));
      expect(p.hayMas, isFalse);
    });
  });

  group('contactos', () {
    Map<String, dynamic> contacto(int id) => {
      'id': id,
      'nombre': 'Contacto $id',
      'telefono': '+591 7000000$id',
      'cargo': null,
      'es_principal': id == 1,
    };

    test('mapea la página con su cursor', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'GET',
        '/api/clientes/mi/contactos',
        cuerpo: {
          'contactos': [contacto(1), contacto(2)],
          'siguiente_cursor': 'k',
        },
      );
      final p = await ContactosRed(red.http).pagina();
      expect(p.items.map((c) => c.id), [1, 2]);
      expect(p.siguiente, 'k');
      expect(
        red.servidor.de('GET', '/api/clientes/mi/contactos').single.query,
        {'limite': 20},
      );
    });

    test('sin siguiente_cursor es página única', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'GET',
        '/api/clientes/mi/contactos',
        cuerpo: {
          'contactos': [contacto(1)],
        },
      );
      final p = await ContactosRed(red.http).pagina();
      expect(p.hayMas, isFalse);
    });
  });

  group('avisos', () {
    Map<String, dynamic> aviso(int id) => {
      'id': id,
      'tipo': 'mensaje_nuevo',
      'titulo': 'Aviso $id',
      'recurso_tipo': 'solicitud',
      'recurso_id': 1,
      'leida': false,
      'creada_en': '2026-11-24T12:00:00+00:00',
    };

    test('con siguiente_cursor hay más páginas', () {
      final b = Bandeja.deJson({
        'data': [aviso(1), aviso(2)],
        'no_leidas': 2,
        'siguiente_cursor': 'n',
      });
      expect(b.avisos, hasLength(2));
      expect(b.siguiente, 'n');
      expect(b.hayMas, isTrue);
    });

    test('sin siguiente_cursor es página única', () {
      final b = Bandeja.deJson({
        'data': [aviso(1)],
        'no_leidas': 1,
        'siguiente_cursor': null,
      });
      expect(b.siguiente, isNull);
      expect(b.hayMas, isFalse);
    });
  });

  group('chat', () {
    test('antes trae los más viejos y expone cursor_antes', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'GET',
        '/api/solicitudes/5/mensajes',
        cuerpo: {
          'mensajes': [
            {
              'id': 7,
              'texto': 'Hola',
              'creado_en': '2026-11-24T12:00:00+00:00',
              'propio': false,
            },
          ],
          'cursor': '9',
          'cursor_antes': '7',
        },
      );
      final p = await SeguimientoRed(red.http).mensajes('5', antes: '12');
      expect(p.mensajes.single.texto, 'Hola');
      expect(p.cursorAntes, '7');
      final q = red.servidor.de('GET', '/api/solicitudes/5/mensajes').single;
      expect(q.query['antes'], '12');
      expect(q.query['limite'], 50);
    });

    test('sin cursor_antes ya no hay mensajes más viejos', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'GET',
        '/api/solicitudes/5/mensajes',
        cuerpo: {'mensajes': <Object>[]},
      );
      final p = await SeguimientoRed(red.http).mensajes('5');
      expect(p.cursorAntes, isNull);
    });
  });

  group('Mis ofertas del piloto', () {
    Map<String, dynamic> oferta(int id) => {
      'id': id,
      'uuid_cliente': 'u$id',
      'solicitud_id': 6,
      'numero': 1,
      'autor': 'proveedor',
      'tipo': 'acepta_propuesta',
      'precio_ha': '120.0000',
      'monto_estimado': '1200.00',
      'estado': 'vigente',
      'es_definitiva': false,
      'vence_en': '2026-11-26T06:03:45+00:00',
    };

    test('pagina con cursor y respeta siguiente_cursor', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'GET',
        '/api/ofertas',
        cuerpo: {
          'ofertas': [oferta(1), oferta(2)],
          'siguiente_cursor': 'o2',
        },
      );
      final p = await NegociacionRed(
        MarketplaceHttp(red.api),
      ).misOfertasPagina(desde: 'o1');
      expect(p.items, hasLength(2));
      expect(p.siguiente, 'o2');
      expect(red.servidor.de('GET', '/api/ofertas').single.query, {
        'cursor': 'o1',
        'limite': 20,
      });
    });

    test('sin siguiente_cursor es página única', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'GET',
        '/api/ofertas',
        cuerpo: {
          'ofertas': [oferta(1)],
        },
      );
      final p = await NegociacionRed(
        MarketplaceHttp(red.api),
      ).misOfertasPagina();
      expect(p.hayMas, isFalse);
    });
  });

  group('Mis solicitudes', () {
    test(
      'usa el resumen y los campos nuevos del ítem sin llamadas extra',
      () async {
        final red = EntornoRed();
        final item = solicitudJson(id: 8, estado: 'adjudicada')
          ..['oferta_adjudicada'] = {
            'proveedor_nombre': 'Mamani Agroservicios',
            'proveedor_telefono': '+591 70000000',
          }
          ..['puntaje_cliente'] = 4
          ..['ofertas_vigentes'] = 0;
        red.servidor
          ..responder('GET', '/api/zonas', cuerpo: zonasJson)
          ..responder(
            'GET',
            '/api/solicitudes',
            cuerpo: {
              'solicitudes': [item],
              'pagina': 1,
              'paginas': 1,
              'total': 1,
              'resumen': {
                'hectareas_fumigadas': '120.5000',
                'hectareas_por_mes': [
                  {'mes': '2026-11', 'hectareas': '120.5000'},
                ],
                'conteos': {'todas': 3, 'activas': 1, 'terminadas': 2},
              },
            },
          );
        final p = await SolicitudesRed(red.http, red.fuente).pagina();
        final r = p.resumen!;
        expect(r.hectareasFumigadas, Decimal.parse('120.5'));
        expect(r.todas, 3);
        expect(r.activas, 1);
        expect(r.terminadas, 2);
        expect(r.hectareasDe(DateTime(2026, 11)), Decimal.parse('120.5'));
        final s = p.pagina.items.single;
        expect(s.nombreProveedor, 'Mamani Agroservicios');
        expect(s.puntajeDelCliente, 4);
        expect(p.pagina.hayMas, isFalse);
        // Nada de llamadas por solicitud para el proveedor ni la calificación.
        expect(red.servidor.de('GET', '/api/ofertas/14'), isEmpty);
        expect(
          red.servidor.de('GET', '/api/solicitudes/8/calificaciones'),
          isEmpty,
        );
      },
    );

    test('sin resumen devuelve null y cae a la lógica actual', () async {
      final red = EntornoRed();
      red.servidor
        ..responder('GET', '/api/zonas', cuerpo: zonasJson)
        ..responder(
          'GET',
          '/api/solicitudes',
          cuerpo: {
            'solicitudes': [
              solicitudJson(
                id: 5,
                estado: 'con_ofertas',
                proveedorId: null,
                ofertaAdjudicadaId: null,
              ),
            ],
            'pagina': 1,
            'paginas': 2,
            'total': 21,
          },
        )
        ..responder(
          'GET',
          '/api/solicitudes/5/ofertas',
          cuerpo: {'ofertas': []},
        );
      final p = await SolicitudesRed(red.http, red.fuente).pagina();
      expect(p.resumen, isNull);
      expect(p.pagina.siguiente, 2);
    });
  });
}
