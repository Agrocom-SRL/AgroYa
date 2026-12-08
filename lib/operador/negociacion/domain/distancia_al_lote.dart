import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/marketplace/dominio/geo.dart';

/// Distancia en línea recta del operador al lote, calculada en el dispositivo
/// con el haversine. La posición del operador no sale del teléfono: este
/// cálculo recibe los dos puntos, devuelve kilómetros y no guarda nada.
abstract final class DistanciaAlLote {
  /// Kilómetros con un decimal («12,4 km»), en decimal exacto.
  static Decimal kilometros(GeoPunto operador, GeoPunto lote) =>
      Decimal.parse(distanciaKm(operador, lote).toStringAsFixed(1));
}
