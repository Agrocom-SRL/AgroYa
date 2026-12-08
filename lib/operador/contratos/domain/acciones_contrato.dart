/// Largo permitido del motivo al rescindir un contrato (lo valida también el
/// servidor con un `422`).
const int largoMinimoMotivoRescision = 10;
const int largoMaximoMotivoRescision = 500;

/// Lo que el proveedor hace sobre un contrato ya adjudicado: rescindirlo
/// (calificar al cliente vive en `lib/operador/calificar_cliente/`). Es un
/// trámite en línea con confirmación del servidor, sin outbox (ADR 0016 y
/// 0025): sin red lanza `SinConexion` y no se guarda nada en el teléfono.
abstract interface class AccionesContratoRepositorio {
  /// `POST /api/solicitudes/{id}/rescindir`. La solicitud pasa a `cancelada`
  /// con quién la rescindió y el motivo. Un `409 estado_no_permite_rescindir`
  /// llega como `OperacionRechazada` con ese `motivo`.
  Future<void> rescindir(int solicitudId, {required String motivo});
}
