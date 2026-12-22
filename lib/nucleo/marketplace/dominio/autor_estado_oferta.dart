/// Quién escribió una oferta de la negociación de una solicitud (`autor` en
/// la API). En cada ronda alterna: el operador abre y el cliente responde.
enum AutorOferta { proveedor, cliente }

/// Estado de una oferta de la negociación (`estado` en la API). Los mismos
/// valores para las dos apps; cada una pone su texto, porque `reemplazada`
/// se lee distinto según quién mira.
enum EstadoOferta {
  vigente,
  aceptada,
  reemplazada,
  rechazada,
  retirada,
  vencida,
  cerrada;

  /// Solo una oferta vigente admite responder.
  bool get activa => this == vigente;
}
