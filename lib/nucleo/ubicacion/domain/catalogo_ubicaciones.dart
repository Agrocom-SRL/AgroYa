/// Catálogo oficial de departamentos y provincias de Bolivia
/// (`GET /api/catalogos/ubicaciones`): solo pone nombre a los códigos del INE
/// que traen los terrenos y las solicitudes. No decide nada: la validez de la
/// ubicación la resuelve el servidor.
class CatalogoUbicaciones {
  const CatalogoUbicaciones({
    this.departamentos = const {},
    this.provincias = const {},
  });

  /// Sin datos: lo que se usa si el catálogo no responde.
  static const vacio = CatalogoUbicaciones();

  /// Lo que se muestra cuando no hay ningún dato de ubicación.
  static const sinIndicar = 'Ubicación sin indicar';

  /// Nombre por código de departamento (dos dígitos).
  final Map<String, String> departamentos;

  /// Nombre por código de provincia (cuatro dígitos).
  final Map<String, String> provincias;

  /// El catálogo a partir del cuerpo del servidor (`data`: departamentos con
  /// sus `provincias`). Ignora lo que no entiende.
  factory CatalogoUbicaciones.deJson(Object? data) {
    final departamentos = <String, String>{};
    final provincias = <String, String>{};
    if (data is List) {
      for (final d in data) {
        if (d is! Map) continue;
        final codigo = d['codigo'];
        final nombre = d['nombre'];
        if (codigo is! String || nombre is! String) continue;
        departamentos[codigo] = nombre;
        final hijas = d['provincias'];
        if (hijas is! List) continue;
        for (final p in hijas) {
          if (p is Map && p['codigo'] is String && p['nombre'] is String) {
            provincias[p['codigo'] as String] = p['nombre'] as String;
          }
        }
      }
    }
    return CatalogoUbicaciones(
      departamentos: departamentos,
      provincias: provincias,
    );
  }

  String? nombreDepartamento(String? codigo) => departamentos[codigo];

  String? nombreProvincia(String? codigo) => provincias[codigo];

  /// La ubicación como se muestra en las dos apps: «Provincia, Departamento»,
  /// con el municipio (texto libre) delante si lo hay: «Cuatro Cañadas ·
  /// Ñuflo de Chávez, Santa Cruz». Muestra solo lo que hay: sin catálogo, el
  /// municipio; sin nada, `null` (la pantalla dice [sinIndicar]).
  String? etiqueta({
    String? departamentoCodigo,
    String? provinciaCodigo,
    String? municipio,
  }) {
    final lugar = [
      ?nombreProvincia(provinciaCodigo),
      ?nombreDepartamento(departamentoCodigo),
    ].join(', ');
    final texto = municipio?.trim() ?? '';
    if (texto.isEmpty) return lugar.isEmpty ? null : lugar;
    return lugar.isEmpty ? texto : '$texto · $lugar';
  }
}
