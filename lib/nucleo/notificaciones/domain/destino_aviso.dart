/// A dónde lleva una notificación al tocarla: la carga `tipo:id` que arma
/// [PresentadorAvisos] a partir de `recurso_tipo` y `recurso_id` del aviso del
/// servidor. Tipos conocidos: `solicitud`, `oferta` y `ticket`; `solicitudes`
/// (id 0) lleva a la lista cuando llegaron varias a la vez.
class DestinoAviso {
  const DestinoAviso(this.tipo, this.id);

  final String tipo;
  final int id;

  /// La carga de la notificación para este destino.
  String get carga => '$tipo:$id';

  /// Lee una carga `tipo:id`; `null` si falta o no tiene esa forma.
  static DestinoAviso? deCarga(String? carga) {
    if (carga == null) return null;
    final corte = carga.lastIndexOf(':');
    if (corte <= 0) return null;
    final id = int.tryParse(carga.substring(corte + 1));
    if (id == null) return null;
    return DestinoAviso(carga.substring(0, corte), id);
  }

  @override
  bool operator ==(Object other) =>
      other is DestinoAviso && other.tipo == tipo && other.id == id;

  @override
  int get hashCode => Object.hash(tipo, id);

  @override
  String toString() => carga;
}
