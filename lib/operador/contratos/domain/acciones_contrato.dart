/// Largo permitido del motivo al rescindir un contrato (lo valida también el
/// servidor con un `422`).
const int largoMinimoMotivoRescision = 10;
const int largoMaximoMotivoRescision = 500;

/// Etiquetas con las que el proveedor describe al cliente
/// (`POST /api/solicitudes/{id}/calificar-cliente`). Catálogo cerrado.
enum EtiquetaCliente {
  puntualidad('puntualidad', 'Puntualidad'),
  comunicacion('comunicacion', 'Comunicación'),
  accesoLote('acceso_lote', 'Acceso al lote'),
  claridadPedido('claridad_pedido', 'Claridad del pedido');

  const EtiquetaCliente(this.codigo, this.etiqueta);

  /// Valor que viaja al servidor.
  final String codigo;
  final String etiqueta;
}

/// Lo que el proveedor hace sobre un contrato ya adjudicado: calificar al
/// cliente (rescindir va por `TrabajoRepositorio`). Son trámites en línea con confirmación del servidor,
/// sin outbox (ADR 0016 y 0025): sin red lanzan `SinConexion` y no se guarda
/// nada en el teléfono.
abstract interface class AccionesContratoRepositorio {
  /// `POST /api/solicitudes/{id}/calificar-cliente`. Se guarda una sola vez
  /// por servicio: repetir la llamada no la cambia.
  Future<void> calificarCliente(
    int solicitudId, {
    required int estrellas,
    Set<EtiquetaCliente> etiquetas = const {},
    String? comentario,
  });
}
