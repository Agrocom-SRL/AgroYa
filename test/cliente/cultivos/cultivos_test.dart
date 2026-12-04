import 'package:agroya/cliente/cultivos/domain/grupo_cultivo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

Lote _lote(String id, String cultivo, String ha) => Lote(
  id: id,
  nombre: 'Lote $id',
  ubicacion: 'Warnes, Santa Cruz',
  cultivo: cultivo,
  hectareas: Decimal.parse(ha),
  poligono: const [GeoPunto(-17.0, -62.0)],
);

void main() {
  test('agrupa por cultivo, suma hectáreas y ordena de mayor a menor', () {
    final grupos = agruparCultivos([
      _lote('1', 'Soya', '120'),
      _lote('2', 'Maíz', '85.5'),
      _lote('3', 'Soya', '30'),
      _lote('4', '', '10'),
    ]);
    expect(grupos.map((g) => g.nombre), ['Soya', 'Maíz']);
    expect(grupos.first.cantidad, 2);
    expect(grupos.first.hectareas, Decimal.parse('150'));
  });

  test('cada grupo trae los nombres de sus propiedades, ordenados', () {
    final grupos = agruparCultivos([
      _lote('B', 'Soya', '120'),
      _lote('A', 'Soya', '30'),
    ]);
    expect(grupos.single.nombres, ['Lote A', 'Lote B']);
  });

  test('un cultivo escrito distinto (mayúsculas, espacios) es el mismo', () {
    final grupos = agruparCultivos([
      _lote('1', 'Soya', '10'),
      _lote('2', ' soya ', '5'),
    ]);
    expect(grupos, hasLength(1));
    expect(grupos.single.nombre, 'Soya');
    expect(grupos.single.clave, 'soya');
  });

  test('sin cultivos definidos no hay grupos', () {
    expect(agruparCultivos([_lote('1', '', '10')]), isEmpty);
  });
}
