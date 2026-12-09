/// Un trabajo que acaba de terminar o de rescindirse mientras la persona
/// estaba en otra pantalla y que el servidor deja calificar. Lo arma cada app
/// con lo que ya leyó; solo guarda lo que el aviso muestra.
class PorCalificar {
  const PorCalificar({
    required this.solicitudId,
    required this.rescindido,
    this.nombre,
  });

  final int solicitudId;

  /// `true` si el trabajo se rescindió; si no, terminó.
  final bool rescindido;

  /// La propiedad (cliente) o la otra parte (operador), si ya estaba cargada.
  final String? nombre;
}
