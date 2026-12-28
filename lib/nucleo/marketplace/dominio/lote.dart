import 'package:decimal/decimal.dart';

import 'foto_terreno.dart';
import 'geo.dart';

/// Dónde queda un terreno, como lo declara el cliente: departamento y
/// provincia del catálogo (códigos del INE, `GET /api/catalogos/ubicaciones`)
/// más el municipio en texto libre. El servidor decide si alcanza
/// para publicar; la app solo lo pide y lo envía.
class UbicacionTerreno {
  const UbicacionTerreno({
    this.departamentoCodigo,
    this.provinciaCodigo,
    this.municipio,
  });

  /// Terreno sin ubicación declarada (uno registrado antes de pedirla).
  static const vacia = UbicacionTerreno();

  final String? departamentoCodigo;
  final String? provinciaCodigo;
  final String? municipio;

  /// Tiene departamento y provincia.
  bool get tieneCodigos =>
      departamentoCodigo != null && provinciaCodigo != null;

  @override
  bool operator ==(Object other) =>
      other is UbicacionTerreno &&
      other.departamentoCodigo == departamentoCodigo &&
      other.provinciaCodigo == provinciaCodigo &&
      other.municipio == municipio;

  @override
  int get hashCode =>
      Object.hash(departamentoCodigo, provinciaCodigo, municipio);
}

/// Terreno del cliente sobre el que se solicita un servicio.
class Lote {
  const Lote({
    required this.id,
    required this.nombre,
    required this.ubicacion,
    required this.cultivo,
    required this.hectareas,
    required this.poligono,
    this.fotos = const [],
    this.lugar = UbicacionTerreno.vacia,
    this.limpieza,
  });

  final String id;
  final String nombre;

  /// Dónde queda, ya armada para mostrar: «Cuatro Cañadas · Ñuflo de
  /// Chávez, Santa Cruz» (municipio, provincia y departamento; solo lo que
  /// el servidor y el catálogo entregan).
  final String ubicacion;

  /// Departamento, provincia, y municipio que declaró el cliente.
  final UbicacionTerreno lugar;

  /// Cultivo que declaró una propiedad antigua, o vacío: hoy se elige en cada
  /// solicitud y esto solo sirve de sugerencia inicial.
  final String cultivo;

  /// Obstáculos que declaró una propiedad antigua (código `limpieza` del
  /// contrato), también solo como sugerencia inicial.
  final String? limpieza;

  /// Superficie declarada, decimal exacto (ADR 0002).
  final Decimal hectareas;

  /// Vértices del contorno, en orden.
  final List<GeoPunto> poligono;

  /// Fotos del estado del terreno (hasta 8), con URL firmada de corta vida.
  final List<FotoTerreno> fotos;

  GeoPunto get centro => centroDe(poligono);

  /// El mismo terreno con otras [fotos].
  Lote conFotos(List<FotoTerreno> fotos) => Lote(
    id: id,
    nombre: nombre,
    ubicacion: ubicacion,
    cultivo: cultivo,
    hectareas: hectareas,
    poligono: poligono,
    fotos: fotos,
    lugar: lugar,
    limpieza: limpieza,
  );
}

/// Hectáreas de un contorno dibujado, como decimal exacto con un decimal.
///
/// La geometría se calcula en `double` (las coordenadas lo son) y se
/// convierte a [Decimal] en este único punto: a partir de acá la superficie
/// es una magnitud de negocio y nunca vuelve a `double` (ADR 0002).
Decimal hectareasDePoligono(List<GeoPunto> poligono) =>
    Decimal.parse((areaMetrosCuadrados(poligono) / 10000).toStringAsFixed(1));
