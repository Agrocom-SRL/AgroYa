// El municipio más cercano a un punto, con el índice real empaquetado.

import 'package:agroya/nucleo/marketplace/dominio/geo.dart';
import 'package:agroya/nucleo/ubicacion/data/buscador_lugares_asset.dart';
import 'package:agroya/nucleo/ubicacion/domain/buscador_lugares.dart';
import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:agroya/nucleo/ubicacion/domain/lugar.dart';
import 'package:agroya/cliente/propiedades/domain/sugerencia_ubicacion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late IndiceLugares lugares;
  setUpAll(
    () async => lugares = await BuscadorLugaresAsset.compartido.indice(),
  );

  SugerenciaUbicacion? en(double lat, double lon) => SugerenciaUbicacion.para(
    GeoPunto(lat, lon),
    lugares: lugares,
    catalogo: CatalogoUbicaciones.demo,
  );

  test('un punto de Santa Cruz da departamento, provincia y municipio', () {
    final s = en(-17.34, -63.25)!;
    expect(s.departamentoCodigo, '07');
    expect(s.provinciaCodigo, isNotNull);
    expect(s.municipio, isNotEmpty);
    expect(en(-17.2, -62.65)!.provinciaCodigo, '0711');
  });

  test('un punto claramente en otro departamento sugiere ese', () {
    expect(en(-16.5, -68.13)!.departamentoCodigo, '02');
    expect(en(-17.3895, -66.1568)!.departamentoCodigo, '03');
    expect(en(-14.83, -64.9)!.departamentoCodigo, '08');
  });

  test('lejos de Bolivia no sugiere nada', () {
    expect(en(0, 0), isNull);
    expect(
      IndiceLugares(const []).municipioMasCercano(const GeoPunto(-17, -63)),
      isNull,
    );
  });

  test('todos los municipios de Santa Cruz cruzan con su departamento, y los '
      'que traen provincia, con su código', () {
    final cruz = lugares.municipios
        .where((m) => m.departamento == 'Santa Cruz')
        .toList();
    expect(cruz, isNotEmpty);
    for (final m in cruz) {
      final s = SugerenciaUbicacion.deMunicipio(m, CatalogoUbicaciones.demo)!;
      expect(s.departamentoCodigo, '07');
      expect(
        s.provinciaCodigo,
        m.provincia == null ? isNull : startsWith('07'),
        reason: '${m.nombre} (${m.provincia})',
      );
    }
  });

  test('un municipio sin provincia deja la provincia por elegir', () {
    const m = Lugar(
      nombre: 'Sin provincia',
      tipo: TipoLugar.municipio,
      punto: GeoPunto(-17, -63),
      departamento: 'Santa Cruz',
    );
    final s = SugerenciaUbicacion.deMunicipio(m, CatalogoUbicaciones.demo)!;
    expect(s.departamentoCodigo, '07');
    expect(s.provinciaCodigo, isNull);
    expect(s.municipio, 'Sin provincia');
  });
}
