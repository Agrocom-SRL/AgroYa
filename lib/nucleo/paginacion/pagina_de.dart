/// Una página de resultados y cómo pedir la siguiente.
///
/// [siguiente] es lo que el servidor entrega para continuar (el número de la
/// siguiente página o un cursor opaco); `null` cuando ya no hay más. La app no
/// interpreta el valor: solo lo devuelve al pedir la página siguiente.
class PaginaDe<T> {
  const PaginaDe({required this.items, this.siguiente});

  /// Una sola página que es toda la lista (endpoints que no paginan).
  const PaginaDe.unica(this.items) : siguiente = null;

  final List<T> items;
  final Object? siguiente;

  bool get hayMas => siguiente != null;
}

/// Pide una página. [desde] es `null` para la primera y, después, el
/// [PaginaDe.siguiente] de la página anterior.
typedef CargadorDePagina<T> = Future<PaginaDe<T>> Function(Object? desde);
