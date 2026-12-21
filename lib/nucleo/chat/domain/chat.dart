import 'package:agroya/nucleo/moderacion/domain/moderacion.dart';

/// Qué es un mensaje del chat (`tipo` del contrato).
enum TipoMensajeChat { texto, foto, sistema }

/// Un mensaje del chat entre el cliente y el proveedor adjudicado, el mismo
/// en las dos apps (ADR 0060, fase 7). Puede ser de texto, una foto con pie
/// opcional o un evento del sistema (adjudicación, finalización o rescisión).
class MensajeChat {
  const MensajeChat({
    required this.id,
    required this.texto,
    required this.creadoEn,
    required this.propio,
    this.claveCliente,
    this.leido = false,
    this.tipo = TipoMensajeChat.texto,
    this.evento,
    this.ruta,
    this.oculto = false,
    this.puedeReportar = false,
    this.reportadoPorMi = false,
  });

  final String id;
  final String texto;
  final DateTime creadoEn;

  /// Lo escribió la cuenta de esta app (el cliente o el proveedor).
  final bool propio;

  /// El `uuid_cliente` con que nació en el dispositivo: un reintento con la
  /// misma clave devuelve el mismo mensaje.
  final String? claveCliente;

  /// La otra parte ya lo leyó (`leido_en`).
  final bool leido;
  final TipoMensajeChat tipo;

  /// Solo en eventos del sistema: `solicitud_adjudicada`,
  /// `solicitud_finalizada` o `solicitud_rescindida`.
  final String? evento;

  /// Solo en fotos: la ruta de descarga (`/api/mensajes/{id}/archivo`) o un
  /// recurso empaquetado de la demo. En una foto, [texto] es el pie.
  final String? ruta;

  /// Soporte ocultó el mensaje al resolver un reporte: se muestra atenuado y
  /// sin foto.
  final bool oculto;

  /// El servidor dice que se puede reportar. En el evento en vivo también
  /// llega `true` para el autor: se combina con [propio].
  final bool puedeReportar;

  /// Ya lo reporté y el reporte sigue abierto.
  final bool reportadoPorMi;

  MensajeChat copiarCon({
    bool? propio,
    bool? puedeReportar,
    bool? reportadoPorMi,
  }) => MensajeChat(
    id: id,
    texto: texto,
    creadoEn: creadoEn,
    propio: propio ?? this.propio,
    claveCliente: claveCliente,
    leido: leido,
    tipo: tipo,
    evento: evento,
    ruta: ruta,
    oculto: oculto,
    puedeReportar: puedeReportar ?? this.puedeReportar,
    reportadoPorMi: reportadoPorMi ?? this.reportadoPorMi,
  );
}

/// Mensajes con el cursor para pedir los siguientes.
class PaginaMensajes {
  const PaginaMensajes({
    required this.mensajes,
    this.cursor,
    this.soloLectura = false,
    this.cursorAntes,
    this.moderacion = const EstadoModeracionChat(),
  });

  final List<MensajeChat> mensajes;
  final String? cursor;

  /// El `antes` para pedir los mensajes más viejos que estos; `null` si ya
  /// no hay (`cursor_antes`).
  final String? cursorAntes;

  /// El plazo del chat cerró: se puede leer, no escribir.
  final bool soloLectura;

  /// Reportar y bloquear: lo que el servidor permite y si el chat cerró por
  /// un bloqueo.
  final EstadoModeracionChat moderacion;
}

/// El chat ya no admite mensajes (cerró el plazo o la solicitud).
class ChatCerrado implements Exception {
  const ChatCerrado();
}

/// De qué lado del chat está la app (ADR 0060, fase 7): decide de quién es
/// cada mensaje que llega en vivo y los textos propios de cada rol.
enum LadoChat {
  cliente,
  proveedor;

  /// El `autor_rol` del contrato con que llegan los mensajes de este lado.
  String get autorRol => name;
}
