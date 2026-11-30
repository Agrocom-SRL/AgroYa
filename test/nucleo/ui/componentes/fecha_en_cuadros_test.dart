// Coherencia de los tres cuadros «Año | Mes | Día» al cambiar año o mes.

import 'package:agrocom_field/nucleo/ui/componentes/fecha_en_cuadros.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // De mañana (martes 24 de noviembre de 2026) a un año.
  final primero = DateTime(2026, 11, 24);
  final ultimo = DateTime(2027, 11, 23);

  test('completa solo con los tres cuadros', () {
    expect(FechaEnCuadros.vacia.fecha, isNull);
    expect(FechaEnCuadros.vacia.estaVacia, isTrue);
    expect(const FechaEnCuadros(anio: 2027, mes: 2).fecha, isNull);
    expect(
      FechaEnCuadros.de(DateTime(2027, 2, 8, 15)).fecha,
      DateTime(2027, 2, 8),
    );
  });

  test('sin nada elegido, la vista arranca en el primer mes elegible', () {
    expect(FechaEnCuadros.vacia.anioVista(primero, ultimo), 2026);
    expect(FechaEnCuadros.vacia.mesVista(primero, ultimo), 11);
    expect(
      const FechaEnCuadros(anio: 2027).mesVista(primero, ultimo),
      1,
      reason: 'en 2027 todos los meses hasta noviembre son elegibles',
    );
  });

  test('cambiar el mes conserva el día si existe; si no, el último', () {
    final fecha = FechaEnCuadros.de(DateTime(2027, 1, 31));
    expect(fecha.conMes(2, primero, ultimo).fecha, DateTime(2027, 2, 28));
    expect(fecha.conMes(3, primero, ultimo).fecha, DateTime(2027, 3, 31));
  });

  test('cambiar el año acerca la fecha al rango', () {
    // 15 de diciembre de 2026 en 2027 cae fuera: el último día elegible.
    final diciembre = FechaEnCuadros.de(DateTime(2026, 12, 15));
    expect(diciembre.conAnio(2027, primero, ultimo).fecha, ultimo);
    // 10 de marzo de 2027 en 2026 cae antes: el primer día elegible.
    final marzo = FechaEnCuadros.de(DateTime(2027, 3, 10));
    expect(marzo.conAnio(2026, primero, ultimo).fecha, primero);
  });

  test('a medias, el mes se acerca al elegible del año nuevo', () {
    const enero = FechaEnCuadros(anio: 2027, mes: 1);
    expect(
      enero.conAnio(2026, primero, ultimo),
      const FechaEnCuadros(anio: 2026, mes: 11),
    );
    expect(
      FechaEnCuadros.vacia.conMes(12, primero, ultimo),
      const FechaEnCuadros(anio: 2026, mes: 12),
      reason: 'sin año, el mes cae en el año a la vista',
    );
    expect(
      const FechaEnCuadros(anio: 2027).conAnio(2026, primero, ultimo),
      const FechaEnCuadros(anio: 2026),
    );
  });

  test('ajustada a un rango nuevo', () {
    final nuevoPrimero = DateTime(2026, 11, 26);
    final nuevoUltimo = DateTime(2026, 12, 7);
    expect(
      FechaEnCuadros.de(
        DateTime(2026, 11, 24),
      ).ajustadaA(nuevoPrimero, nuevoUltimo).fecha,
      nuevoPrimero,
    );
    expect(
      const FechaEnCuadros(
        anio: 2027,
        mes: 3,
      ).ajustadaA(nuevoPrimero, nuevoUltimo),
      const FechaEnCuadros(anio: 2026, mes: 12),
    );
    expect(
      FechaEnCuadros.vacia.ajustadaA(nuevoPrimero, nuevoUltimo),
      FechaEnCuadros.vacia,
    );
  });
}
