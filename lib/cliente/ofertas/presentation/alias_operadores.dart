import '../domain/oferta_recibida.dart';

/// Nombre con que el comparador muestra a cada piloto antes de adjudicar:
/// «Piloto A», «Piloto B»… Antes de adjudicar el cliente no ve nombre,
/// teléfono ni foto del piloto (CLAUDE.md, «Datos del cliente»), aunque la
/// oferta los traiga.
///
/// La letra es estable mientras la pantalla vive: se asigna en el orden en
/// que cada piloto aparece por primera vez (el orden del servidor en la
/// primera lectura) y no cambia al reordenar, filtrar ni contraofertar
/// (una contraoferta cambia el id de la oferta, no el piloto).
class AliasPilotos {
  final _indices = <String, int>{};

  /// Registra a los pilotos de [ofertas] que todavía no tienen letra.
  void registrar(Iterable<OfertaRecibida> ofertas) {
    for (final o in ofertas) {
      _indices.putIfAbsent(o.proveedor.id, () => _indices.length);
    }
  }

  /// La letra del piloto [proveedorId]; si no estaba, la recibe ahora.
  String letra(String proveedorId) =>
      deIndice(_indices.putIfAbsent(proveedorId, () => _indices.length));

  /// «A» a «Z»; desde el 27, el número («27»).
  static String deIndice(int indice) =>
      indice < 26 ? String.fromCharCode(0x41 + indice) : '${indice + 1}';
}
