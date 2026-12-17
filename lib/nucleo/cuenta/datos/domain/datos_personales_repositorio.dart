import 'datos_personales.dart';

/// Datos personales de la cuenta: una sola edición libre y, después,
/// solicitudes de cambio que aprueba un administrador (ADR 0051 de la app,
/// ADR 0088 de `agroya-web`). Todo en línea.
abstract interface class DatosPersonalesRepositorio {
  /// `false` cuando la app no compuso esta función: no se muestra la entrada.
  bool get disponible;

  Future<EstadoDatosPersonales> cargar();

  /// Guarda [datos] y gasta la única edición. Si ya se usó, el servidor
  /// responde `409 edicion_agotada` (`OperacionRechazada`).
  Future<EstadoDatosPersonales> editarUnaVez(DatosEditables datos);

  /// Pide cambiar [datos] (solo los que cambian) con el [motivo] escrito.
  Future<SolicitudCambio> solicitarCambio({
    required String motivo,
    required DatosEditables datos,
  });
}
