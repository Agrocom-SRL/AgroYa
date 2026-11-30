import 'package:agrocom_field/nucleo/marketplace/dominio/geo.dart';
import 'package:agrocom_field/nucleo/ubicacion/data/buscador_lugares_asset.dart';
import 'package:agrocom_field/nucleo/ubicacion/data/licencia_lugares.dart';
import 'package:flutter/foundation.dart';
import 'package:agrocom_field/nucleo/ubicacion/domain/buscador_lugares.dart';
import 'package:agrocom_field/nucleo/ubicacion/domain/lugar.dart';
import 'package:flutter_test/flutter_test.dart';

Lugar _lugar(
  String nombre, {
  TipoLugar tipo = TipoLugar.localidad,
  int poblacion = 0,
  String departamento = 'Santa Cruz',
}) => Lugar(
  nombre: nombre,
  tipo: tipo,
  punto: const GeoPunto(-17, -62),
  departamento: departamento,
  provincia: 'Prov',
  poblacion: poblacion,
);

void main() {
  group('normalizarTexto', () {
    test('quita tildes, mayúsculas, signos y espacios de más', () {
      expect(normalizarTexto('  San Matías '), 'san matias');
      expect(normalizarTexto('CUATRO CAÑADAS'), 'cuatro canadas');
      expect(normalizarTexto('Villa-Montes, Tarija'), 'villa montes tarija');
      expect(normalizarTexto('Ñuflo de Chávez'), 'nuflo de chavez');
    });
  });

  group('IndiceLugares', () {
    final indice = IndiceLugares([
      _lugar('San Matías', poblacion: 6352),
      _lugar('San Matías', tipo: TipoLugar.municipio, poblacion: 14470),
      _lugar('San Mateo'),
      _lugar('Cuatro Cañadas', tipo: TipoLugar.municipio, poblacion: 22845),
      _lugar('Ángel Sandoval', tipo: TipoLugar.provincia, poblacion: 15000),
      _lugar('Puerto San Matías Viejo', poblacion: 99999),
      for (var i = 0; i < 20; i++) _lugar('Santa Rosa $i', poblacion: i),
    ]);

    test('«san mat» encuentra San Matías sin tilde', () {
      final r = indice.buscar('san mat');
      expect(r.map((l) => l.nombre), contains('San Matías'));
      expect(r.map((l) => l.nombre), contains('San Mateo'));
    });

    test('no distingue tildes ni mayúsculas en ningún sentido', () {
      expect(indice.buscar('CANADAS').single.nombre, 'Cuatro Cañadas');
      expect(indice.buscar('cuatro cañ').single.nombre, 'Cuatro Cañadas');
      expect(indice.buscar('angel').single.nombre, 'Ángel Sandoval');
      expect(indice.buscar('ÁNGEL sando').single.nombre, 'Ángel Sandoval');
    });

    test('busca por comienzo de palabra, no por cualquier parte', () {
      expect(indice.buscar('atias'), isEmpty);
      expect(indice.buscar('matias san').length, 3);
    });

    test('primero lo que empieza con el texto; luego tipo y población', () {
      final r = indice.buscar('san matias');
      // «Puerto San Matías Viejo» tiene más población, pero no empieza con
      // el texto: va al final. La localidad va antes que el municipio.
      expect(r.map((l) => (l.nombre, l.tipo)).toList(), [
        ('San Matías', TipoLugar.localidad),
        ('San Matías', TipoLugar.municipio),
        ('Puerto San Matías Viejo', TipoLugar.localidad),
      ]);
    });

    test('devuelve como máximo 8 resultados, por población', () {
      final r = indice.buscar('santa ros');
      expect(r, hasLength(IndiceLugares.limite));
      expect(r.first.nombre, 'Santa Rosa 19');
      expect(indice.buscar('santa', limite: 3), hasLength(3));
    });

    test('con menos de dos letras no busca', () {
      expect(indice.buscar(''), isEmpty);
      expect(indice.buscar('s'), isEmpty);
      expect(indice.buscar(' s '), isEmpty);
      expect(indice.buscar('qqq'), isEmpty);
    });
  });

  group('BuscadorLugaresAsset', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('el índice empaquetado tiene San Matías en Ángel Sandoval', () async {
      final buscador = BuscadorLugaresAsset();
      final indice = await buscador.indice();
      expect(indice.cantidad, greaterThan(500));
      final r = await buscador.buscar('san matias');
      final pueblo = r.firstWhere((l) => l.tipo == TipoLugar.localidad);
      expect(pueblo.nombre, 'San Matías');
      expect(pueblo.provincia, 'Ángel Sandoval');
      expect(pueblo.departamento, 'Santa Cruz');
      expect(pueblo.punto.latitud, closeTo(-16.36, 0.05));
      expect(pueblo.punto.longitud, closeTo(-58.40, 0.05));
      expect(r.length, lessThanOrEqualTo(IndiceLugares.limite));
    });

    test('lee el formato compacto', () {
      final lugares = BuscadorLugaresAsset.leerLugares('''
{"departamentos":["Beni","Santa Cruz"],
 "provincias":[["Warnes",1]],
 "lugares":[["Warnes",0,-17.5,-63.1,0,1,100],["Riberalta",2,-11.0,-66.1,-1,0,0]]}
''');
      expect(lugares, [
        const Lugar(
          nombre: 'Warnes',
          tipo: TipoLugar.provincia,
          punto: GeoPunto(-17.5, -63.1),
          departamento: 'Santa Cruz',
          provincia: 'Warnes',
          poblacion: 100,
        ),
        const Lugar(
          nombre: 'Riberalta',
          tipo: TipoLugar.localidad,
          punto: GeoPunto(-11, -66.1),
          departamento: 'Beni',
        ),
      ]);
    });
  });

  test('la atribución CC BY de GeoNames entra en las licencias', () async {
    registrarLicenciaLugares();
    final entradas = await LicenseRegistry.licenses.toList();
    final geonames = entradas.where((e) => e.packages.contains('GeoNames'));
    expect(geonames, isNotEmpty);
    expect(
      geonames.first.paragraphs.map((p) => p.text).join(),
      contains('CC BY 4.0'),
    );
  });
}
