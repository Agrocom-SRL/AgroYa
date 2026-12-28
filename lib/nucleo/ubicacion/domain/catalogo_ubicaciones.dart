import 'buscador_lugares.dart' show normalizarTexto;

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

  /// Santa Cruz: con el que abre el formulario de una propiedad.
  static const departamentoPorDefecto = '07';

  /// Provincias que GeoNames (el índice de lugares) escribe distinto que el
  /// catálogo del servidor, ya normalizadas: índice → catálogo.
  static const _provinciasConOtroNombre = {
    'sur cinti': 'sud cinti',
    'esteban arze': 'esteban arce',
    'general jose ballivian': 'jose ballivian',
    'abaroa': 'eduardo abaroa',
    'litoral de atacama': 'litoral',
    'puerto de mejillones': 'mejillones',
    'sud carangas': 'sur carangas',
    'general bilbao': 'bernardino bilbao',
    'sur chichas': 'sud chichas',
    'sur lipez': 'sud lipez',
    'manuel maria caballero': 'caballero',
    'arce': 'aniceto arce',
    'aviles': 'jose maria aviles',
    'o connor': 'burdett o connor',
  };

  /// Los nueve departamentos del INE con su código; es lo que el operador
  /// elige en «Departamentos donde trabajo».
  static const departamentosOficiales = {
    '01': 'Chuquisaca',
    '02': 'La Paz',
    '03': 'Cochabamba',
    '04': 'Oruro',
    '05': 'Potosí',
    '06': 'Tarija',
    '07': 'Santa Cruz',
    '08': 'Beni',
    '09': 'Pando',
  };

  /// Los nueve departamentos con unas pocas provincias, para la demo y las
  /// pruebas (los códigos son los del catálogo del servidor).
  static const demo = CatalogoUbicaciones(
    departamentos: departamentosOficiales,
    provincias: {
      '0101': 'Oropeza',
      '0102': 'Azurduy',
      '0201': 'Murillo',
      '0202': 'Omasuyos',
      '0301': 'Cercado',
      '0309': 'Quillacollo',
      '0401': 'Cercado',
      '0501': 'Tomás Frías',
      '0601': 'Cercado',
      '0603': 'Gran Chaco',
      '0701': 'Andrés Ibáñez',
      '0702': 'Warnes',
      '0703': 'Velasco',
      '0704': 'Ichilo',
      '0705': 'Chiquitos',
      '0706': 'Sara',
      '0707': 'Cordillera',
      '0708': 'Vallegrande',
      '0709': 'Florida',
      '0710': 'Obispo Santistevan',
      '0711': 'Ñuflo de Chávez',
      '0712': 'Ángel Sandóval',
      '0713': 'Caballero',
      '0714': 'Germán Busch',
      '0715': 'Guarayos',
      '0801': 'Cercado',
      '0802': 'Vaca Díez',
      '0901': 'Nicolás Suárez',
    },
  );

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

  /// El código del departamento llamado [nombre], sin distinguir tildes ni
  /// mayúsculas.
  String? codigoDepartamento(String nombre) =>
      _codigoDe(departamentos, normalizarTexto(nombre));

  /// El código de la provincia [nombre] dentro de su departamento (hay
  /// provincias con el mismo nombre en varios).
  String? codigoProvincia(String departamentoCodigo, String? nombre) {
    if (nombre == null) return null;
    final buscado = normalizarTexto(nombre);
    final propias = provinciasDe(departamentoCodigo);
    return _codigoDe(propias, buscado) ??
        _codigoDe(propias, _provinciasConOtroNombre[buscado]);
  }

  static String? _codigoDe(Map<String, String> nombres, String? buscado) {
    for (final e in nombres.entries) {
      if (normalizarTexto(e.value) == buscado) return e.key;
    }
    return null;
  }

  /// El catálogo no trajo ningún departamento (no cargó): no se puede elegir.
  bool get sinDatos => departamentos.isEmpty;

  /// Las provincias de un departamento, por código. El código de la
  /// provincia empieza con el del departamento (INE: dos dígitos y cuatro).
  Map<String, String> provinciasDe(String? departamentoCodigo) => {
    if (departamentoCodigo != null)
      for (final e in provincias.entries)
        if (e.key.startsWith(departamentoCodigo)) e.key: e.value,
  };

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
