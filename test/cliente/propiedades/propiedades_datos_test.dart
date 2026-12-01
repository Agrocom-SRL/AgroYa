import 'package:agrocom_field/cliente/propiedades/data/propiedades_red.dart';
import 'package:agrocom_field/cliente/propiedades/domain/propiedad.dart';
import 'package:agrocom_field/cliente/propiedades/domain/reglas_propiedad.dart';
import 'package:agrocom_field/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';
import 'ayudas_propiedades.dart';

PropiedadNueva _nueva({String? accesos, String? clave}) => PropiedadNueva(
  lote: Lote(
    id: 'lote-local',
    nombre: 'El Palmar',
    zona: 'Ubicación marcada',
    cultivo: 'Soya',
    hectareas: Decimal.parse('420.5'),
    poligono: const [GeoPunto(-17.231412, -62.887101)],
  ),
  tipoTerreno: TipoTerreno.muchosObstaculos,
  distanciaKm: Decimal.fromInt(12),
  accesos: accesos,
  claveIdempotencia: clave,
);

void main() {
  group('ReglasPropiedad', () {
    test('lee números con coma o punto, sin perder decimales', () {
      expect(ReglasPropiedad.decimal('85,5'), Decimal.parse('85.5'));
      expect(ReglasPropiedad.decimal('120.25'), Decimal.parse('120.25'));
      expect(ReglasPropiedad.decimal('12a'), isNull);
      expect(ReglasPropiedad.hectareas('0'), isNull);
      expect(ReglasPropiedad.distancia('').valida, isTrue);
      expect(ReglasPropiedad.distancia('x').valida, isFalse);
    });
  });

  group('PropiedadesDemo', () {
    test('lo guardado aparece en las propiedades y en los lotes', () async {
      final repo = PropiedadesControladas();
      final guardada = await repo.demo.guardar(_nueva(accesos: 'Tranca'));
      expect(guardada.terreno, TipoTerreno.muchosObstaculos);
      expect(guardada.ubicacion, const GeoPunto(-17.231412, -62.887101));
      final todas = (await repo.demo.propiedades()).items;
      expect(todas.map((p) => p.id), contains(guardada.id));
      final lotes = await repo.solicitudes.lotesDelCliente();
      expect(lotes.map((l) => l.id), contains(guardada.id));
    });

    test('sin red de la demo lanza SinConexion', () async {
      final repo = PropiedadesControladas();
      repo.almacen.sinRed = true;
      expect(repo.demo.propiedades(), throwsA(isA<SinConexion>()));
    });
  });

  group('PropiedadesRed', () {
    late EntornoRed red;
    late PropiedadesRed repo;

    setUp(() {
      red = EntornoRed();
      repo = PropiedadesRed(red.api, red.http, red.fuente);
      red.servidor.responder('GET', '/api/zonas', cuerpo: zonasJson);
    });

    test('lee el punto, la limpieza y la distancia del terreno', () async {
      red.servidor.responder(
        'GET',
        '/api/terrenos',
        cuerpo: {
          'terrenos': [
            {
              ...terrenoJson(),
              'geometria': {
                'type': 'Point',
                'coordinates': [-62.887101, -17.231412],
              },
              'referencias_acceso': 'Tranca norte',
              'limpieza': 'algunos_obstaculos',
              'distancia_hacienda_km': '12.50',
            },
          ],
        },
      );
      final p = (await repo.propiedades()).items.single;
      expect(p.ubicacion, const GeoPunto(-17.231412, -62.887101));
      expect(p.accesos, 'Tranca norte');
      expect(p.terreno, TipoTerreno.algunosObstaculos);
      expect(p.distanciaKm, Decimal.parse('12.5'));
    });

    test('un terreno viejo trae el punto en las referencias y se lee de '
        'ahí', () async {
      red.servidor.responder(
        'GET',
        '/api/terrenos',
        cuerpo: {
          'terrenos': [
            {
              ...terrenoJson(),
              'referencias_acceso':
                  'Ubicación: -17.231412, -62.887101\nTranca norte',
            },
          ],
        },
      );
      final lista = (await repo.propiedades()).items;
      final p = lista.single;
      expect(p.ubicacion, const GeoPunto(-17.231412, -62.887101));
      expect(p.accesos, 'Tranca norte');
      expect(p.terreno, isNull, reason: 'el terreno no lo tiene');
      expect(p.distanciaKm, isNull);
      expect(p.hectareas, Decimal.parse('80'));
    });

    test('guarda con el punto, la limpieza, la distancia y su uuid', () async {
      red.servidor.responder(
        'POST',
        '/api/terrenos',
        codigo: 201,
        cuerpo: {
          'terreno': {
            ...terrenoJson(id: 44, hectareas: '420.5000'),
            'nombre': 'El Palmar',
            'geometria': {
              'type': 'Point',
              'coordinates': [-62.887101, -17.231412],
            },
            'referencias_acceso': 'Tranca norte',
            'limpieza': 'muchos_obstaculos',
            'distancia_hacienda_km': '12.00',
          },
        },
      );
      final p = await repo.guardar(
        _nueva(
          accesos: 'Tranca norte',
          clave: '7c1d2e3f-4a5b-4c6d-8e7f-9a0b1c2d3e01',
        ),
      );
      final cuerpo =
          red.servidor.de('POST', '/api/terrenos').single.cuerpo! as Map;
      expect(cuerpo['nombre'], 'El Palmar');
      expect(cuerpo['hectareas'], '420.5');
      expect(cuerpo['cultivo'], 'Soya');
      expect(cuerpo['uuid_cliente'], '7c1d2e3f-4a5b-4c6d-8e7f-9a0b1c2d3e01');
      expect(cuerpo['geometria'], {
        'type': 'Point',
        'coordinates': [-62.887101, -17.231412],
      });
      expect(cuerpo['referencias_acceso'], 'Tranca norte');
      expect(cuerpo['limpieza'], 'muchos_obstaculos');
      expect(cuerpo['distancia_hacienda_km'], '12');
      expect(p.id, '44');
      expect(p.ubicacion, const GeoPunto(-17.231412, -62.887101));
      expect(p.terreno, TipoTerreno.muchosObstaculos);
      expect(p.distanciaKm, Decimal.parse('12'));
    });

    test(
      'un reintento manda el mismo uuid y recibe el mismo terreno',
      () async {
        final terreno = {
          ...terrenoJson(id: 44),
          'geometria': {
            'type': 'Point',
            'coordinates': [-62.887101, -17.231412],
          },
        };
        red.servidor.responder(
          'POST',
          '/api/terrenos',
          secuencia: [
            (201, {'terreno': terreno}),
            (200, {'terreno': terreno}),
          ],
        );
        final nueva = _nueva(clave: '7c1d2e3f-4a5b-4c6d-8e7f-9a0b1c2d3e01');
        final primera = await repo.guardar(nueva);
        final segunda = await repo.guardar(nueva);
        final uuids = red.servidor
            .de('POST', '/api/terrenos')
            .map((p) => (p.cuerpo! as Map)['uuid_cliente'])
            .toSet();
        expect(uuids, {'7c1d2e3f-4a5b-4c6d-8e7f-9a0b1c2d3e01'});
        expect(segunda.id, primera.id);
      },
    );

    test('un 422 llega como errores por campo', () async {
      red.servidor.responder(
        'POST',
        '/api/terrenos',
        codigo: 422,
        cuerpo: {
          'message': 'Los datos no son válidos.',
          'errors': {
            'hectareas': ['Las hectáreas deben ser mayores que 0.'],
            'departamento_codigo': ['No existe.'],
          },
        },
      );
      expect(
        repo.guardar(_nueva()),
        throwsA(
          isA<PropiedadRechazada>()
              .having((e) => e.porCampo, 'por campo', {
                CampoPropiedad.hectareas:
                    'Las hectáreas deben ser mayores que 0.',
              })
              .having((e) => e.mensaje, 'mensaje', 'Los datos no son válidos.'),
        ),
      );
    });

    test('sin red lanza SinConexion', () async {
      red.servidor.sinRed = true;
      expect(repo.guardar(_nueva()), throwsA(isA<SinConexion>()));
    });

    test('las referencias sin ubicación son todo accesos', () {
      final r = PropiedadesRed.leerReferencias('Camino al sur');
      expect(r.punto, isNull);
      expect(r.accesos, 'Camino al sur');
      expect(PropiedadesRed.leerReferencias(null).accesos, isNull);
    });
  });
}
