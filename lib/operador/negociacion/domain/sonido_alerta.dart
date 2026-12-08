/// El tono corto que acompaña a la alerta de nueva solicitud.
///
/// Suena una sola vez por alerta, sin bucle, y la implementación respeta el
/// modo silencio del sistema. Quien lo llama decide si corresponde (avisos
/// activados y operador «Disponible»); esta interfaz solo suena.
abstract interface class SonidoAlerta {
  /// Reproduce el tono y vibra si el sistema lo permite. No lanza.
  Future<void> sonar();
}

/// No hace nada: producción sin plataforma y pruebas que no miran el sonido.
class SonidoAlertaSilencioso implements SonidoAlerta {
  const SonidoAlertaSilencioso();

  @override
  Future<void> sonar() async {}
}
