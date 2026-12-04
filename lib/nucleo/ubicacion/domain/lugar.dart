import '../../marketplace/dominio/geo.dart';

/// Qué es un [Lugar] del índice: de lo más amplio a lo más puntual.
enum TipoLugar {
  /// Provincia de un departamento.
  provincia,

  /// Municipio (su punto es el centro aproximado del municipio).
  municipio,

  /// Localidad poblada: ciudad, pueblo o comunidad.
  localidad,
}

/// Un lugar de Bolivia para ubicar el mapa: no es la propiedad, sino la
/// lugar donde la persona empieza a buscarla («San Matías», «Cuatro
/// Cañadas»). Lo da un índice empaquetado en la app, sin red.
class Lugar {
  const Lugar({
    required this.nombre,
    required this.tipo,
    required this.punto,
    required this.departamento,
    this.provincia,
    this.poblacion = 0,
  });

  final String nombre;
  final TipoLugar tipo;
  final GeoPunto punto;
  final String departamento;

  /// Provincia a la que pertenece; nula si el índice no la conoce (en una
  /// provincia, su propio nombre).
  final String? provincia;

  /// Habitantes según la fuente; 0 si no los declara.
  final int poblacion;

  @override
  bool operator ==(Object other) =>
      other is Lugar &&
      other.nombre == nombre &&
      other.tipo == tipo &&
      other.punto == punto &&
      other.departamento == departamento &&
      other.provincia == provincia;

  @override
  int get hashCode => Object.hash(nombre, tipo, punto, departamento, provincia);

  @override
  String toString() => 'Lugar($nombre, $tipo, $provincia, $departamento)';
}
