import 'package:decimal/decimal.dart';

import 'foto_terreno.dart';
import 'geo.dart';

/// Dónde queda un terreno, como lo declara el cliente: departamento y
/// provincia del catálogo (códigos del INE, `GET /api/catalogos/ubicaciones`)
/// más municipio y comunidad en texto libre. El servidor decide si alcanza
/// para publicar; la app solo lo pide y lo envía.
class UbicacionTerreno {
  const UbicacionTerreno({
    this.departamentoCodigo,
    this.provinciaCodigo,
    this.municipio,
    this.comunidad,
  });

  /// Terreno sin ubicación declarada (uno registrado antes de pedirla).
  static const vacia = UbicacionTerreno();

  final String? departamentoCodigo;
  final String? provinciaCodigo;
  final String? municipio;
  final String? comunidad;

  /// Tiene departamento y provincia.
  bool get tieneCodigos =>
      departamentoCodigo != null && provinciaCodigo != null;

  @override
  bool operator ==(Object other) =>
      other is UbicacionTerreno &&
      other.departamentoCodigo == departamentoCodigo &&
      other.provinciaCodigo == provinciaCodigo &&
      other.municipio == municipio &&
      other.comunidad == comunidad;

  @override
  int get hashCode =>
      Object.hash(departamentoCodigo, provinciaCodigo, municipio, comunidad);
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
  });

  final String id;
  final String nombre;

  /// Dónde queda, ya armada para mostrar: «Cuatro Cañadas · Ñuflo de
  /// Chávez, Santa Cruz» (municipio, provincia y departamento; solo lo que
  /// el servidor y el catálogo entregan).
  final String ubicacion;

  /// Departamento, provincia, municipio y comunidad que declaró el cliente.
  final UbicacionTerreno lugar;
  final String cultivo;

  /// Superficie declarada, decimal exacto (ADR 0002).
  final Decimal hectareas;

  /// Vértices del contorno, en orden.
  final List<GeoPunto> poligono;

  /// Fotos del estado del terreno (hasta 8), con URL firmada de corta vida.
  final List<FotoTerreno> fotos;

  GeoPunto get centro => centroDe(poligono);
}

/// Hectáreas de un contorno dibujado, como decimal exacto con un decimal.
///
/// La geometría se calcula en `double` (las coordenadas lo son) y se
/// convierte a [Decimal] en este único punto: a partir de acá la superficie
/// es una magnitud de negocio y nunca vuelve a `double` (ADR 0002).
Decimal hectareasDePoligono(List<GeoPunto> poligono) =>
    Decimal.parse((areaMetrosCuadrados(poligono) / 10000).toStringAsFixed(1));
