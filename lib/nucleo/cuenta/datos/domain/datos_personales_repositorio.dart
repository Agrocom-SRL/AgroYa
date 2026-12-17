import 'datos_personales.dart';

/// Datos personales de la cuenta: edición libre por bloques mientras la
/// cuenta no está aprobada y, después, solicitudes de cambio que aprueba la
/// oficina; el celular se cambia siempre directo (ADR 0056 de la app, ADR
/// 0093 de `agroya-web`). Todo en línea.
abstract interface class DatosPersonalesRepositorio {
  /// `false` cuando la app no compuso esta función: no se muestra la entrada.
  bool get disponible;

  Future<EstadoDatosPersonales> cargar();

  /// Guarda un bloque (`PUT /api/cuenta/datos`). Aprobada la cuenta, cambiar
  /// nombre o documento responde `409 requiere_solicitud`
  /// (`OperacionRechazada`).
  Future<EstadoDatosPersonales> guardar(DatosEditables datos);

  /// Pide cambiar [datos] (solo los que cambian) con el [motivo] escrito.
  Future<SolicitudCambio> solicitarCambio({
    required String motivo,
    required DatosEditables datos,
  });
}
