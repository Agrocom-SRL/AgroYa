import 'package:agroya/cliente/cultivos/domain/grupo_cultivo.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_cultivos.dart';

void main() {
  test('agrupa por cultivo, suma hectáreas y ordena de mayor a menor', () {
    final grupos = agruparCultivos([
      solicitudDe('1', 'Maíz', '85.5'),
      solicitudDe('2', 'Soya', '120'),
      solicitudDe('3', 'Soya', '30'),
      solicitudDe('4', '', '10'),
    ]);
    expect(grupos.map((g) => g.nombre), ['Soya', 'Maíz']);
    expect(grupos.first.cantidad, 2);
    expect(grupos.first.hectareas, Decimal.parse('150'));
  });

  test('la misma propiedad no se nombra dos veces', () {
    final grupos = agruparCultivos([
      solicitudDe('1', 'Soya', '120', propiedad: 'La Cañada'),
      solicitudDe('2', 'Soya', '30', propiedad: 'La Cañada'),
      solicitudDe('3', 'Soya', '30', propiedad: 'El Palmar'),
    ]);
    expect(grupos.single.propiedades, ['La Cañada', 'El Palmar']);
  });

  test('un cultivo escrito distinto (mayúsculas, espacios) es el mismo', () {
    final grupos = agruparCultivos([
      solicitudDe('1', 'Soya', '10'),
      solicitudDe('2', ' soya ', '5'),
    ]);
    expect(grupos.single.nombre, 'Soya');
    expect(grupos.single.clave, 'soya');
  });

  test('ni borradores ni canceladas cuentan; las terminadas sí', () {
    final grupos = agruparCultivos([
      solicitudDe('1', 'Soya', '10', estado: EstadoSolicitud.cancelada),
      solicitudDe('2', 'Trigo', '10', estado: EstadoSolicitud.borrador),
      solicitudDe('3', 'Maíz', '10', estado: EstadoSolicitud.calificada),
    ]);
    expect(grupos.map((g) => g.nombre), ['Maíz']);
  });
}
