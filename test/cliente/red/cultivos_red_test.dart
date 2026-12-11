// `CultivosRed`: PUT del terreno con el cultivo (o `null` para quitarlo) y
// el catálogo `GET /api/catalogos/cultivos`, con y sin el endpoint.

import 'package:agroya/cliente/cultivos/data/cultivos_red.dart';
import 'package:agroya/cliente/cultivos/domain/cultivo_sugerido.dart';
import 'package:agroya/cliente/propiedades/data/propiedades_red.dart';
import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dobles_red.dart';

Map<String, dynamic> _terreno(int id, String nombre, Object? cultivo) => {
  ...terrenoJson(id: id),
  'nombre': nombre,
  'cultivo': cultivo,
  'geometria': {
    'type': 'Point',
    'coordinates': [-63.18, -17.33],
  },
};

void main() {
  late EntornoRed red;
  late CultivosRed repo;

  setUp(() {
    red = EntornoRed();
    repo = CultivosRed(
      red.api,
      red.http,
      PropiedadesRed(red.api, red.http, red.fuente),
    );
  });

  Propiedad propiedad({String cultivo = 'Soya'}) => Propiedad(
    lote: Lote(
      id: '7',
      nombre: 'La Cañada',
      ubicacion: 'Warnes, Santa Cruz',
      cultivo: cultivo,
      hectareas: Decimal.parse('45'),
      poligono: const [GeoPunto(-17.33, -63.18)],
    ),
    terreno: TipoTerreno.algunosObstaculos,
    accesos: 'Por el camino viejo',
  );

  group('propiedades', () {
    test('recorre todas las páginas', () async {
      red.servidor.responder(
        'GET',
        '/api/terrenos',
        secuencia: [
          {
            'terrenos': [_terreno(1, 'Norte', 'Soya')],
            'siguiente_cursor': 'c2',
          },
          {
            'terrenos': [_terreno(2, 'Sur', null)],
            'siguiente_cursor': null,
          },
        ],
      );
      final todas = await repo.propiedades();
      expect(todas.map((p) => p.nombre), ['Norte', 'Sur']);
      expect(todas.last.cultivo, '');
      expect(red.servidor.de('GET', '/api/terrenos'), hasLength(2));
    });
  });

  group('sugerencias', () {
    test('lee los nombres del catálogo sin repetidos', () async {
      red.servidor.responder(
        'GET',
        '/api/catalogos/cultivos',
        cuerpo: {
          'cultivos': [
            {'id': 1, 'nombre': 'Soya'},
            {'id': 2, 'nombre': ' Maíz '},
            {'id': 3, 'nombre': 'soya'},
          ],
        },
      );
      expect((await repo.sugerencias()).map((c) => c.nombre), ['Soya', 'Maíz']);
    });

    test('lee la categoría; sin ella o desconocida es cultivo', () async {
      red.servidor.responder(
        'GET',
        '/api/catalogos/cultivos',
        cuerpo: {
          'cultivos': [
            {'id': 1, 'nombre': 'Soya', 'categoria': 'cultivo'},
            {'id': 2, 'nombre': 'Maíz'},
            {'id': 3, 'nombre': 'Girasol', 'categoria': 'otra'},
            {'id': 13, 'nombre': 'Pasto', 'categoria': 'pastura'},
          ],
        },
      );
      expect(await repo.sugerencias(), const [
        CultivoSugerido('Soya'),
        CultivoSugerido('Maíz'),
        CultivoSugerido('Girasol'),
        CultivoSugerido('Pasto', categoria: CategoriaDeCultivo.pastura),
      ]);
    });

    test('sin el endpoint (404) no hay sugerencias y no falla', () async {
      expect(await repo.sugerencias(), isEmpty);
    });

    test('sin red no hay sugerencias y no falla', () async {
      red.servidor.sinRed = true;
      expect(await repo.sugerencias(), isEmpty);
    });
  });

  group('asignar', () {
    test(
      'PUT del terreno con solo lo obligatorio y el cultivo nuevo',
      () async {
        red.servidor.responder(
          'PUT',
          '/api/terrenos/7',
          cuerpo: {'terreno': _terreno(7, 'La Cañada', 'Girasol')},
        );
        final r = await repo.asignar(propiedad(), '  Girasol ');
        expect(r.cultivo, 'Girasol');
        final cuerpo =
            red.servidor.de('PUT', '/api/terrenos/7').single.cuerpo!
                as Map<String, dynamic>;
        expect(cuerpo['cultivo'], 'Girasol');
        expect(cuerpo['nombre'], 'La Cañada');
        expect(cuerpo['hectareas'], '45');
        // No manda geometría, acceso ni uuid: la API deja intacto lo omitido.
        expect(
          cuerpo.keys,
          unorderedEquals(['nombre', 'hectareas', 'cultivo']),
        );
      },
    );

    test('quitar manda cultivo null', () async {
      red.servidor.responder(
        'PUT',
        '/api/terrenos/7',
        cuerpo: {'terreno': _terreno(7, 'La Cañada', null)},
      );
      final r = await repo.asignar(propiedad(), null);
      expect(r.cultivo, '');
      final cuerpo =
          red.servidor.de('PUT', '/api/terrenos/7').single.cuerpo!
              as Map<String, dynamic>;
      expect(cuerpo.containsKey('cultivo'), isTrue);
      expect(cuerpo['cultivo'], isNull);
    });

    test('un cultivo en blanco también quita', () async {
      red.servidor.responder(
        'PUT',
        '/api/terrenos/7',
        cuerpo: {'terreno': _terreno(7, 'La Cañada', null)},
      );
      await repo.asignar(propiedad(), '   ');
      final cuerpo =
          red.servidor.de('PUT', '/api/terrenos/7').single.cuerpo!
              as Map<String, dynamic>;
      expect(cuerpo['cultivo'], isNull);
    });

    test('sin red lanza SinConexion', () async {
      red.servidor.sinRed = true;
      await expectLater(
        repo.asignar(propiedad(), 'Trigo'),
        throwsA(isA<SinConexion>()),
      );
    });

    test('un rechazo del servidor lanza OperacionRechazada', () async {
      red.servidor.responder(
        'PUT',
        '/api/terrenos/7',
        codigo: 422,
        cuerpo: {
          'message': 'El cultivo no puede pasar de 80 caracteres.',
          'errors': {
            'cultivo': ['El cultivo no puede pasar de 80 caracteres.'],
          },
        },
      );
      await expectLater(
        repo.asignar(propiedad(), 'Trigo'),
        throwsA(isA<OperacionRechazada>()),
      );
    });
  });
}
