import '../solicitar/domain/solicitud_repositorio.dart';

/// Catálogo de productos por presentación tal como lo publica
/// `GET /api/catalogos/productos`: los nombres que se muestran y, por cada
/// nombre, el código que acepta `productos` en `POST /api/solicitudes`.
class CatalogoProductosApi {
  const CatalogoProductosApi(this.codigos);

  /// Por presentación, nombre visible → código del contrato, en el orden en
  /// que se ofrecen.
  final Map<TipoProducto, Map<String, String>> codigos;

  /// Los nombres que se ofrecen por presentación.
  Map<TipoProducto, List<String>> get nombres => {
    for (final e in codigos.entries) e.key: e.value.keys.toList(),
  };

  /// El catálogo empaquetado en la app, que vale sin red o si el servidor no
  /// responde: los mismos códigos que `GET /api/catalogos/productos`.
  static final empaquetado = CatalogoProductosApi({
    TipoProducto.liquido: {
      CatalogoProductos.insecticida: 'insecticida',
      CatalogoProductos.herbicida: 'herbicida',
      CatalogoProductos.fungicida: 'fungicida',
      CatalogoProductos.fertilizante: 'fertilizante',
      CatalogoProductos.coadyuvante: 'coadyuvante',
      CatalogoProductos.antiespumante: 'antiespumante',
    },
    TipoProducto.solido: {
      CatalogoProductos.fertilizante: 'fertilizante',
      CatalogoProductos.semillaDePasto: 'semilla_pasto',
    },
  });

  /// Lee la respuesta de `GET /api/catalogos/productos`. Devuelve `null` si
  /// no trae ningún producto que la app sepa ofrecer.
  static CatalogoProductosApi? leer(Map<String, dynamic> json) {
    final tipos = json['tipos_insumo'];
    if (tipos is! List) return null;
    final codigos = <TipoProducto, Map<String, String>>{};
    for (final t in tipos) {
      if (t is! Map) continue;
      final tipo = MapeoCatalogo.tipoProductoDe(t['codigo']);
      final productos = t['productos'];
      if (tipo == null || productos is! List) continue;
      final porNombre = <String, String>{};
      for (final p in productos) {
        if (p is! Map) continue;
        final codigo = p['codigo'];
        final nombre = p['nombre'];
        if (codigo is String && nombre is String && nombre.isNotEmpty) {
          porNombre[nombre] = codigo;
        }
      }
      if (porNombre.isNotEmpty) codigos[tipo] = porNombre;
    }
    return codigos.isEmpty ? null : CatalogoProductosApi(codigos);
  }

  /// Separa los productos marcados («Herbicida, Coadyuvante») en los códigos
  /// del catálogo de [tipo] y lo que no está en él (texto escrito a mano).
  ({List<String> codigos, List<String> otros}) separar(
    String productos,
    TipoProducto tipo,
  ) {
    final delTipo = codigos[tipo] ?? empaquetado.codigos[tipo] ?? const {};
    final encontrados = <String>[];
    final otros = <String>[];
    for (final crudo in productos.split(',')) {
      final nombre = crudo.trim();
      if (nombre.isEmpty) continue;
      final codigo = delTipo[nombre];
      if (codigo == null) {
        otros.add(nombre);
      } else if (!encontrados.contains(codigo)) {
        encontrados.add(codigo);
      }
    }
    return (codigos: encontrados, otros: otros);
  }
}

/// Traducción entre los catálogos del dominio del cliente y los códigos del
/// contrato (`limpieza`, `disposicion_lotes`, `tipo_insumo`, `motivo_urgencia`). Funciones puras: se prueban sin red.
abstract final class MapeoCatalogo {
  static String limpieza(TipoTerreno t) => switch (t) {
    TipoTerreno.limpio => 'limpio',
    TipoTerreno.algunosObstaculos => 'algunos_obstaculos',
    TipoTerreno.muchosObstaculos => 'muchos_obstaculos',
  };

  static TipoTerreno? limpiezaDe(Object? codigo) => switch (codigo) {
    'limpio' => TipoTerreno.limpio,
    'algunos_obstaculos' => TipoTerreno.algunosObstaculos,
    'muchos_obstaculos' => TipoTerreno.muchosObstaculos,
    _ => null,
  };

  static String tipoInsumo(TipoProducto t) => switch (t) {
    TipoProducto.liquido => 'liquido',
    TipoProducto.solido => 'solido',
  };

  static TipoProducto? tipoProductoDe(Object? codigo) => switch (codigo) {
    'liquido' => TipoProducto.liquido,
    'solido' => TipoProducto.solido,
    _ => null,
  };

  /// Los códigos de `disposicion_lotes` son los nombres del enum.
  static String disposicionLotes(DisposicionLotes d) => d.name;

  static DisposicionLotes? disposicionLotesDe(Object? codigo) =>
      switch (codigo) {
        'continuos' => DisposicionLotes.continuos,
        'separados' => DisposicionLotes.separados,
        'distantes' => DisposicionLotes.distantes,
        _ => null,
      };

  /// Los códigos de `motivo_urgencia` son los nombres del enum.
  static String motivoUrgencia(MotivoUrgencia m) => m.name;
}
