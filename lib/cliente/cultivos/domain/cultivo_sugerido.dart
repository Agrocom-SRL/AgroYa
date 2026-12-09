/// A qué lista pertenece un cultivo del catálogo. La app no decide la
/// categoría de un nombre: solo agrupa con la que manda el servidor.
enum CategoriaDeCultivo {
  cultivo,
  pastura;

  /// La categoría que manda el servidor; sin ella o con un valor que la app
  /// no conoce, es [cultivo].
  static CategoriaDeCultivo desdeApi(Object? valor) =>
      valor == 'pastura' ? pastura : cultivo;
}

/// Un cultivo del catálogo (`GET /api/catalogos/cultivos`) con su categoría.
/// Lo que se guarda y se envía sigue siendo solo el [nombre].
class CultivoSugerido {
  const CultivoSugerido(
    this.nombre, {
    this.categoria = CategoriaDeCultivo.cultivo,
  });

  final String nombre;
  final CategoriaDeCultivo categoria;

  @override
  bool operator ==(Object other) =>
      other is CultivoSugerido &&
      other.nombre == nombre &&
      other.categoria == categoria;

  @override
  int get hashCode => Object.hash(nombre, categoria);

  @override
  String toString() => 'CultivoSugerido($nombre, ${categoria.name})';
}

/// Los cultivos separados por categoría, en el orden del catálogo
/// (primero [CategoriaDeCultivo.cultivo], luego [CategoriaDeCultivo.pastura]).
/// Una categoría sin elementos no aparece.
List<(CategoriaDeCultivo, List<CultivoSugerido>)> agruparPorCategoria(
  Iterable<CultivoSugerido> cultivos,
) {
  final grupos = <(CategoriaDeCultivo, List<CultivoSugerido>)>[];
  for (final c in CategoriaDeCultivo.values) {
    final lista = [
      for (final x in cultivos)
        if (x.categoria == c) x,
    ];
    if (lista.isNotEmpty) grupos.add((c, lista));
  }
  return grupos;
}

/// El catálogo de ejemplo (`MODO_DEMO` y respaldo sin servidor).
const cultivosSugeridosDemo = [
  CultivoSugerido('Soya'),
  CultivoSugerido('Maíz'),
  CultivoSugerido('Girasol'),
  CultivoSugerido('Trigo'),
  CultivoSugerido('Sorgo'),
  CultivoSugerido('Arroz'),
  CultivoSugerido('Caña de azúcar'),
  CultivoSugerido('Pasto', categoria: CategoriaDeCultivo.pastura),
  CultivoSugerido('Potrero', categoria: CategoriaDeCultivo.pastura),
];
