/// Dónde está la oferta del operador en la bandeja del cliente, tal como lo
/// dice el servidor. Nunca hay posición en la cola ni datos de otros
/// operadores: solo uno de estos tres estados.
enum EstadoColaOferta {
  /// Espera fuera de la bandeja del cliente.
  enCola,

  /// Está en la bandeja y el cliente la abrió.
  laEstaViendo,

  /// El cliente conversa con el operador sobre ella.
  enConversacion;

  /// El estado que dice el servidor (`en_cola`, `en_bandeja` o
  /// `en_conversacion`); `null` si no lo informó o es un cierre.
  static EstadoColaOferta? deCodigo(String? codigo) => switch (codigo) {
    'en_cola' => enCola,
    'en_bandeja' => laEstaViendo,
    'en_conversacion' => enConversacion,
    _ => null,
  };

  /// El servidor permite conversar: el cliente respondió y hay una
  /// conversación abierta. La app no deduce esto de otro dato.
  bool get permiteConversar => this == enConversacion;
}
