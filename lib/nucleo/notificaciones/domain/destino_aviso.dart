/// A dónde lleva una notificación al tocarla: la carga que arma
/// [PresentadorAvisos] a partir de `recurso_tipo` y `recurso_id` del aviso del
/// servidor. Tipos conocidos: `solicitud`, `oferta`, `ticket` y
/// `solicitud_cambio_datos` (lleva a «Mis datos»); `solicitudes` (id 0) lleva
/// a la lista cuando llegaron varias a la vez.
///
/// Opcionalmente lleva el tipo del aviso ([tipoDeAviso], p. ej.
/// `mensaje_nuevo`) y el estado de la solicitud si se conoce ([estado]), para
/// abrir el chat o navegar por estado. La carga es `tipo:id` y, si hay esos
/// datos, `tipo:id?t=<tipoDeAviso>&e=<estado>`; una carga vieja sigue válida.
class DestinoAviso {
  const DestinoAviso(this.tipo, this.id, {this.tipoDeAviso, this.estado});

  /// Tipo de recurso (`solicitud`, `oferta`, `ticket`...).
  final String tipo;
  final int id;

  /// Tipo del aviso del servidor (`mensaje_nuevo`, `solicitud_adjudicada`...).
  final String? tipoDeAviso;

  /// Estado de la solicitud, si el aviso lo trae.
  final String? estado;

  /// El aviso es un mensaje del chat: conviene abrir la conversación.
  bool get esMensaje => tipoDeAviso == 'mensaje_nuevo';

  /// La carga de la notificación para este destino.
  String get carga {
    final partes = [
      if (tipoDeAviso != null && tipoDeAviso!.isNotEmpty)
        't=${Uri.encodeQueryComponent(tipoDeAviso!)}',
      if (estado != null && estado!.isNotEmpty)
        'e=${Uri.encodeQueryComponent(estado!)}',
    ];
    final base = '$tipo:$id';
    return partes.isEmpty ? base : '$base?${partes.join('&')}';
  }

  /// Lee una carga; `null` si falta o no tiene esa forma.
  static DestinoAviso? deCarga(String? carga) {
    if (carga == null) return null;
    final interrogante = carga.indexOf('?');
    final base = interrogante < 0 ? carga : carga.substring(0, interrogante);
    final corte = base.lastIndexOf(':');
    if (corte <= 0) return null;
    final id = int.tryParse(base.substring(corte + 1));
    if (id == null) return null;
    String? t;
    String? e;
    if (interrogante >= 0) {
      try {
        final extra = Uri.splitQueryString(carga.substring(interrogante + 1));
        t = extra['t'];
        e = extra['e'];
      } on Object {
        // Parte extra ilegible: se ignora y queda el destino básico.
      }
    }
    return DestinoAviso(
      base.substring(0, corte),
      id,
      tipoDeAviso: (t == null || t.isEmpty) ? null : t,
      estado: (e == null || e.isEmpty) ? null : e,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DestinoAviso &&
      other.tipo == tipo &&
      other.id == id &&
      other.tipoDeAviso == tipoDeAviso &&
      other.estado == estado;

  @override
  int get hashCode => Object.hash(tipo, id, tipoDeAviso, estado);

  @override
  String toString() => carga;
}
