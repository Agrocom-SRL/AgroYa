import 'dart:typed_data';

import 'package:agroya/nucleo/chat/domain/chat.dart';

/// Chat de un servicio adjudicado entre el cliente y su proveedor, el mismo
/// en las dos apps (ADR 0060, fase 7). Online-first (ADR 0017): se lee al
/// abrir y cuando el bus de cambios avisa, y se escribe en línea; sin red
/// lanza `SinConexion` y con el chat cerrado, `ChatCerrado`.
abstract interface class ChatRepositorio {
  /// Convierte el mensaje que llega por el socket (`mensaje.nuevo`) en un
  /// [MensajeChat]; `null` si no se puede leer. El `propio` del socket no
  /// sirve: lo corrige el chat con el autor.
  MensajeChat? mensajeDeEvento(Map<String, dynamic> json);

  /// Mensajes posteriores a [despues] (todos si es `null`), en orden. Con
  /// [antes] (`0` parte del final) los más viejos que ese id: el historial al
  /// subir el chat.
  Future<PaginaMensajes> mensajes(
    String solicitudId, {
    String? despues,
    String? antes,
  });

  /// Envía un mensaje. [claveCliente] nace al escribirlo y se reutiliza en
  /// cada reintento: el servidor devuelve el mismo mensaje.
  Future<MensajeChat> enviarMensaje(
    String solicitudId, {
    required String texto,
    required String claveCliente,
  });

  /// Envía una foto por el chat. [bytes] ya vienen comprimidos a menos de
  /// 300 KB (invariante 7); [pie] es opcional (hasta 280 caracteres).
  /// [claveCliente] hace idempotente el reintento, como en el texto.
  Future<MensajeChat> enviarFoto(
    String solicitudId, {
    required Uint8List bytes,
    required String claveCliente,
    String? pie,
  });

  /// Descarga una foto (del chat o del dron) con la sesión de la cuenta.
  Future<Uint8List> archivo(String ruta);

  /// Marca leídos los mensajes de la otra parte hasta el id [cursor].
  Future<void> marcarLeidos(String solicitudId, String cursor);
}
