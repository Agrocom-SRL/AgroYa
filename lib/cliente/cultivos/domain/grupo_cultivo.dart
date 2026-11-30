import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';

/// Un cultivo con sus propiedades y su superficie total.
class GrupoCultivo {
  const GrupoCultivo(this.nombre, this.propiedades, this.hectareas);

  final String nombre;
  final int propiedades;
  final Decimal hectareas;
}

/// Agrupa las propiedades por cultivo; las que no tienen cultivo no cuentan.
/// Orden: más hectáreas primero.
List<GrupoCultivo> agruparCultivos(List<Lote> lotes) {
  final mapa = <String, (int, Decimal)>{};
  for (final l in lotes) {
    final c = l.cultivo.trim();
    if (c.isEmpty) continue;
    final (n, ha) = mapa[c] ?? (0, Decimal.zero);
    mapa[c] = (n + 1, ha + l.hectareas);
  }
  return [
    for (final e in mapa.entries) GrupoCultivo(e.key, e.value.$1, e.value.$2),
  ]..sort((a, b) => b.hectareas.compareTo(a.hectareas));
}
