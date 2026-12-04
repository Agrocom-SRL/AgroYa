import '../domain/oferta_recibida.dart';

/// Nombre con que el comparador muestra a cada operador antes de adjudicar:
/// «Operador A», «Operador B»… Antes de adjudicar el cliente no ve nombre,
/// teléfono ni foto del operador (CLAUDE.md, «Datos del cliente»), aunque la
/// oferta los traiga.
///
/// La letra es estable mientras la pantalla vive: se asigna en el orden en
/// que cada operador aparece por primera vez (el orden del servidor en la
/// primera lectura) y no cambia al reordenar, filtrar ni contraofertar
/// (una contraoferta cambia el id de la oferta, no el operador).
class AliasOperadores {
  final _indices = <String, int>{};

  /// Registra a los operadores de [ofertas] que todavía no tienen letra.
  void registrar(Iterable<OfertaRecibida> ofertas) {
    for (final o in ofertas) {
      _indices.putIfAbsent(o.proveedor.id, () => _indices.length);
    }
  }

  /// La letra del operador [proveedorId]; si no estaba, la recibe ahora.
  String letra(String proveedorId) =>
      deIndice(_indices.putIfAbsent(proveedorId, () => _indices.length));

  /// «A» a «Z»; desde el 27, el número («27»).
  static String deIndice(int indice) =>
      indice < 26 ? String.fromCharCode(0x41 + indice) : '${indice + 1}';
}
