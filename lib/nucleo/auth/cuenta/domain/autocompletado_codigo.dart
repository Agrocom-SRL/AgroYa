/// Recibe el código de WhatsApp que la plataforma detecta sola (Android).
///
/// El código nunca se guarda ni se escribe en logs: vive solo en el flujo
/// hasta que la pantalla lo usa. El campo manual siempre queda de respaldo.
abstract interface class AutocompletadoCodigo {
  /// Pide a la plataforma prepararse para recibir el código.
  Future<void> iniciar();

  /// Emite el código de 6 dígitos cuando llega.
  Stream<String> get codigos;

  /// Deja de escuchar y cierra el flujo.
  Future<void> detener();
}

/// No hace nada: para iOS, pruebas y demo.
class AutocompletadoCodigoNulo implements AutocompletadoCodigo {
  const AutocompletadoCodigoNulo();

  @override
  Stream<String> get codigos => const Stream<String>.empty();

  @override
  Future<void> detener() async {}

  @override
  Future<void> iniciar() async {}
}
