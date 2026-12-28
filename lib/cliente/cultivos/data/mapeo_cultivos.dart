import '../domain/cultivo_sugerido.dart';

/// Lee el catálogo de `GET /api/catalogos/cultivos`
/// (`{cultivos: [{id, nombre, categoria}]}`), a mano (ADR 0001). Sin
/// `categoria`, o con un valor desconocido, el cultivo es de la categoría
/// «cultivo». Quita repetidos por nombre y conserva el orden del servidor.
abstract final class MapeoCultivos {
  /// Sin espacios de más, y `null` si quedó vacío.
  static String? _limpio(String nombre) {
    final t = nombre.trim().replaceAll(RegExp(r'\s+'), ' ');
    return t.isEmpty ? null : t;
  }

  static List<CultivoSugerido> sugeridos(Object? lista) {
    if (lista is! List) return const [];
    final vistos = <String>{};
    return [
      for (final c in lista)
        if (c is Map && c['nombre'] is String)
          if (_limpio(c['nombre'] as String) case final n?)
            if (vistos.add(n.toLowerCase()))
              CultivoSugerido(
                n,
                categoria: CategoriaDeCultivo.desdeApi(c['categoria']),
              ),
    ];
  }
}
