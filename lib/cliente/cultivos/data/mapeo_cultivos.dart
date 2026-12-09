import '../domain/cultivo_sugerido.dart';
import '../domain/cultivos_repositorio.dart';

/// Lee el catálogo de `GET /api/catalogos/cultivos`
/// (`{cultivos: [{id, nombre, categoria}]}`), a mano (ADR 0001). Sin
/// `categoria`, o con un valor desconocido, el cultivo es de la categoría
/// «cultivo». Quita repetidos por nombre y conserva el orden del servidor.
abstract final class MapeoCultivos {
  static List<CultivoSugerido> sugeridos(Object? lista) {
    if (lista is! List) return const [];
    final vistos = <String>{};
    return [
      for (final c in lista)
        if (c is Map && c['nombre'] is String)
          if (cultivoLimpio(c['nombre'] as String) case final n?)
            if (vistos.add(n.toLowerCase()))
              CultivoSugerido(
                n,
                categoria: CategoriaDeCultivo.desdeApi(c['categoria']),
              ),
    ];
  }
}
