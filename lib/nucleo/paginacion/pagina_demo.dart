/// Pagina listas de datos de demostración como lo hace el servidor (de a
/// [tamano], páginas desde 1), para que la presentación recorra el mismo
/// camino de «cargar más» que la app real.
abstract final class PaginaDemo {
  static const int tamano = 20;

  /// Los elementos de la [pagina] (desde 1); vacía si se pasa del final.
  static List<T> de<T>(List<T> lista, int pagina) {
    final desde = (pagina - 1) * tamano;
    if (pagina < 1 || desde >= lista.length) return const [];
    final hasta = desde + tamano;
    return lista.sublist(desde, hasta > lista.length ? lista.length : hasta);
  }

  /// Cuántas páginas ocupa una lista de [total] elementos (al menos una).
  static int paginas(int total) =>
      total <= tamano ? 1 : (total + tamano - 1) ~/ tamano;
}
