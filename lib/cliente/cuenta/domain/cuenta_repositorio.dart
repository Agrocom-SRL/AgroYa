/// Estado de aprobación de la cuenta tal como lo informa el servidor
/// (`Cliente.estado`, ADR 0046). La app solo lo muestra: quien decide si se
/// puede publicar es el servidor (`403 cuenta_no_aprobada`).
enum EstadoCuentaCliente {
  aprobado,
  pendiente,
  rechazado,
  suspendido;

  bool get aprobada => this == aprobado;

  /// El aviso de la cuenta ofrece ir a la verificación de identidad (una
  /// cuenta suspendida no puede subir fotos).
  bool get puedeVerificar => this == pendiente || this == rechazado;

  /// Sin dato, aprobada: si no lo está, el servidor lo dirá al publicar.
  static EstadoCuentaCliente desdeApi(Object? valor) => switch (valor) {
    'pendiente' => pendiente,
    'rechazado' => rechazado,
    'suspendido' || 'baja' => suspendido,
    _ => aprobado,
  };
}

/// Datos de la cuenta del cliente.
class CuentaCliente {
  const CuentaCliente({
    required this.nombre,
    required this.empresa,
    required this.telefono,
    required this.usuario,
    required this.serviciosTotales,
    this.estado = EstadoCuentaCliente.aprobado,
    this.id,
  });

  final String nombre;
  final String empresa;
  final String telefono;
  final String usuario;
  final int serviciosTotales;
  final EstadoCuentaCliente estado;

  /// Id de la cuenta (para el avatar); nulo si el servidor no lo trae.
  final String? id;
}

abstract interface class CuentaRepositorio {
  Future<CuentaCliente> cuenta();
}
