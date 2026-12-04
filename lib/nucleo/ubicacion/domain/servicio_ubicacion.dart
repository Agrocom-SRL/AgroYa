import '../../marketplace/dominio/dominio.dart';

/// Qué tan listo está el permiso de ubicación.
enum PermisoUbicacion {
  concedido,
  denegado,
  denegadoParaSiempre,
  servicioApagado,
}

/// Lectura puntual de la ubicación del dispositivo. La app solo la pide
/// cuando una función la necesita (por ejemplo, la distancia al lote), con el
/// motivo explicado antes del permiso; no hay seguimiento ni envío al
/// servidor.
abstract interface class ServicioUbicacion {
  Future<PermisoUbicacion> estado();

  /// Muestra el diálogo del sistema.
  Future<PermisoUbicacion> pedir();

  Future<GeoPunto?> actual();
}
