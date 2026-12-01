import 'pagina_de.dart';

/// El contrato de paginación por cursor de la API: `cursor` y `limite` al
/// pedir, `siguiente_cursor` (cadena o `null`) junto a la lista al responder.
/// Una API que aún no lo entrega (sin la clave) se trata como una sola
/// página: es el fin de la lista.
abstract final class CursorApi {
  /// Elementos por página que pide la app.
  static const int limite = 20;

  /// Los parámetros para pedir la página que sigue a [desde] (`null` pide la
  /// primera). [extra] suma los filtros propios del endpoint.
  static Map<String, dynamic> query(
    Object? desde, {
    Map<String, dynamic> extra = const {},
  }) => {...extra, 'cursor': ?desde, 'limite': limite};

  /// El cursor de la página siguiente que trae el [cuerpo], o `null`.
  static String? siguiente(Map<String, dynamic> cuerpo) {
    final s = cuerpo['siguiente_cursor'];
    return s is String && s.isNotEmpty ? s : null;
  }

  /// Arma la página con los [items] ya mapeados y el cursor del [cuerpo].
  static PaginaDe<T> pagina<T>(Map<String, dynamic> cuerpo, List<T> items) =>
      PaginaDe(items: items, siguiente: siguiente(cuerpo));
}
