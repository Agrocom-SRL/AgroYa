/// De dónde sale el token de push del aparato. La implementación real es
/// Firebase Messaging; sin configuración (o en pruebas) se usa
/// [FuenteTokenPushNula].
///
/// El token nunca se escribe en un log ni en un mensaje de error.
abstract interface class FuenteTokenPush {
  /// `false` si este build no trae configuración de push: no hay token.
  bool get configurada;

  /// Token actual del aparato, o `null` si no hay.
  Future<String?> obtenerToken();

  /// Emite el token nuevo cada vez que el servicio lo renueva.
  Stream<String> get renovaciones;

  /// Pide el permiso de notificaciones del sistema. Devuelve si quedó
  /// concedido.
  Future<bool> pedirPermiso();
}

/// Sin proveedor de push: sin token, sin renovaciones y sin permiso.
class FuenteTokenPushNula implements FuenteTokenPush {
  const FuenteTokenPushNula();

  @override
  bool get configurada => false;

  @override
  Future<String?> obtenerToken() async => null;

  @override
  Stream<String> get renovaciones => const Stream.empty();

  @override
  Future<bool> pedirPermiso() async => false;
}
