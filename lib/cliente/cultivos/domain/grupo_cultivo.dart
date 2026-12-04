import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';

/// Un cultivo con las propiedades que lo tienen y su superficie total.
class GrupoCultivo {
  const GrupoCultivo(this.nombre, this.propiedades, this.hectareas);

  final String nombre;
  final List<Lote> propiedades;
  final Decimal hectareas;

  int get cantidad => propiedades.length;

  /// Los nombres de las propiedades, en el orden de la lista.
  List<String> get nombres => [for (final p in propiedades) p.nombre];

  /// La clave con la que se reconoce el cultivo: sin mayúsculas ni espacios
  /// de más, así «Soya» y «soya » son el mismo.
  String get clave => claveDeCultivo(nombre);
}

/// Clave de comparación de un cultivo escrito a mano.
String claveDeCultivo(String nombre) => nombre.trim().toLowerCase();

/// Agrupa las propiedades por cultivo; las que no tienen cultivo no cuentan.
/// Orden: más hectáreas primero; dentro de un cultivo, por nombre.
List<GrupoCultivo> agruparCultivos(List<Lote> lotes) {
  final nombres = <String, String>{};
  final porClave = <String, List<Lote>>{};
  for (final l in lotes) {
    final c = l.cultivo.trim();
    if (c.isEmpty) continue;
    final clave = claveDeCultivo(c);
    nombres.putIfAbsent(clave, () => c);
    (porClave[clave] ??= []).add(l);
  }
  return [
    for (final e in porClave.entries)
      GrupoCultivo(
        nombres[e.key]!,
        [...e.value]..sort((a, b) => a.nombre.compareTo(b.nombre)),
        e.value.fold(Decimal.zero, (suma, l) => suma + l.hectareas),
      ),
  ]..sort((a, b) => b.hectareas.compareTo(a.hectareas));
}
