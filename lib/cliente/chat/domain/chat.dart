/// Qué es un mensaje del chat (`tipo` del contrato).
enum TipoMensajeChat { texto, foto, sistema }

/// Un mensaje del chat entre el cliente y el operador adjudicado. Puede ser de
/// texto, una foto con pie opcional o un evento del sistema (adjudicación,
/// finalización o rescisión).
class MensajeChat {
  const MensajeChat({
    required this.id,
    required this.texto,
    required this.creadoEn,
    required this.propio,
    this.claveCliente,
    this.tipo = TipoMensajeChat.texto,
    this.evento,
    this.ruta,
  });

  final String id;
  final String texto;
  final DateTime creadoEn;

  /// Lo escribió el cliente.
  final bool propio;
  final String? claveCliente;
  final TipoMensajeChat tipo;

  /// Solo en eventos del sistema: `solicitud_adjudicada`,
  /// `solicitud_finalizada` o `solicitud_rescindida`.
  final String? evento;

  /// Solo en fotos: la ruta de descarga (`/api/mensajes/{id}/archivo`) o un
  /// recurso empaquetado de la demo. En una foto, [texto] es el pie.
  final String? ruta;
}

/// Mensajes con el cursor para pedir los siguientes.
class PaginaMensajes {
  const PaginaMensajes({
    required this.mensajes,
    this.cursor,
    this.soloLectura = false,
    this.cursorAntes,
  });

  final List<MensajeChat> mensajes;
  final String? cursor;

  /// El `antes` para pedir los mensajes más viejos que estos; `null` si ya
  /// no hay (`cursor_antes`).
  final String? cursorAntes;

  /// El plazo del chat cerró: se puede leer, no escribir.
  final bool soloLectura;
}

/// El chat ya no admite mensajes (cerró el plazo o la solicitud).
class ChatCerrado implements Exception {
  const ChatCerrado();
}
