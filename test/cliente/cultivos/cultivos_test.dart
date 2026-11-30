import 'package:agrocom_field/cliente/cultivos/presentation/cultivos_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

Lote _lote(String id, String cultivo, String ha) => Lote(
  id: id,
  nombre: 'Lote $id',
  zona: 'Zona',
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
    expect(grupos.first.propiedades, 2);
    expect(grupos.first.hectareas, Decimal.parse('150'));
  });

  test('sin cultivos definidos no hay grupos', () {
    expect(agruparCultivos([_lote('1', '', '10')]), isEmpty);
  });
}
