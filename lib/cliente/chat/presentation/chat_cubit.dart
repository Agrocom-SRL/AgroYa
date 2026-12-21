import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../nucleo/envivo/domain/puente_socket.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/moderacion/domain/moderacion.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';

enum FaseChat { cargando, lista, error }

/// Por qué no salió un mensaje.
enum FalloMensaje { sinConexion, cerrado, desconocido }

class ChatEstado {
  const ChatEstado({
    required this.fase,
    this.mensajes = const [],
    this.cursor,
    this.soloLectura = false,
    this.enviando = false,
    this.pendiente,
    this.fallo,
    this.sinConexion = false,
    this.cursorAntes,
    this.cargandoAnteriores = false,
    this.errorAnteriores = false,
    this.moderacion = const EstadoModeracionChat(),
  });

  final FaseChat fase;

  /// El `antes` de los mensajes más viejos aún por traer; `null` si ya se
  /// llegó al principio del chat.
  final String? cursorAntes;
  final bool cargandoAnteriores;
  final bool errorAnteriores;

  /// Lo que el servidor permite reportar y bloquear, y si el chat cerró por
  /// un bloqueo.
  final EstadoModeracionChat moderacion;
  final List<MensajeChat> mensajes;
  final String? cursor;

  /// El plazo del chat cerró: se lee, no se escribe.
  final bool soloLectura;
  final bool enviando;

  /// Texto que viaja al servidor: la pantalla lo muestra como una burbuja
  /// «Enviando…» al final de la lista.
  final String? pendiente;
  final FalloMensaje? fallo;

  /// La última lectura falló por falta de red.
  final bool sinConexion;

  ChatEstado copiarCon({
    FaseChat? fase,
    List<MensajeChat>? mensajes,
    String? cursor,
    bool? soloLectura,
    bool? enviando,
    Object? pendiente = _igual,
    Object? fallo = _igual,
    bool? sinConexion,
    String? Function()? cursorAntes,
    bool? cargandoAnteriores,
    bool? errorAnteriores,
    EstadoModeracionChat? moderacion,
  }) => ChatEstado(
    fase: fase ?? this.fase,
    mensajes: mensajes ?? this.mensajes,
    cursor: cursor ?? this.cursor,
    soloLectura: soloLectura ?? this.soloLectura,
    enviando: enviando ?? this.enviando,
    pendiente: identical(pendiente, _igual)
        ? this.pendiente
        : pendiente as String?,
    fallo: identical(fallo, _igual) ? this.fallo : fallo as FalloMensaje?,
    sinConexion: sinConexion ?? this.sinConexion,
    cursorAntes: cursorAntes != null ? cursorAntes() : this.cursorAntes,
    cargandoAnteriores: cargandoAnteriores ?? this.cargandoAnteriores,
    errorAnteriores: errorAnteriores ?? this.errorAnteriores,
    moderacion: moderacion ?? this.moderacion,
  );
}

const _igual = Object();

/// Chat entre el cliente y el operador adjudicado. Texto solamente: las fotos
/// viajan como evidencia de avance. El cliente escribe en línea; la lectura
/// es por cursor; la pantalla vuelve a leer cuando el bus de cambios avisa de
/// un mensaje nuevo o la app vuelve a primer plano.
class ChatCubit extends Cubit<ChatEstado> {
  ChatCubit({
    required ChatRepositorio repositorio,
    required this.solicitudId,
    Uuid? uuid,
    PuenteSocket? puente,
    Future<int?> Function()? proveedorId,
  }) : _repositorio = repositorio,
       _puente = puente,
       _proveedorId = proveedorId,
       _uuid = uuid ?? const Uuid(),
       super(const ChatEstado(fase: FaseChat.cargando));

  final ChatRepositorio _repositorio;
  final String solicitudId;
  final Uuid _uuid;
  final PuenteSocket? _puente;
  final Future<int?> Function()? _proveedorId;
  StreamSubscription<Map<String, dynamic>>? _enVivo;
  int? _conversacion;
  var _leyendo = false;

  /// Se suscribe a la conversación por el socket (`mensaje.nuevo`). Sin
  /// puente, sin proveedor adjudicado o sin socket no hace nada: sigue el
  /// refresco por el bus de cambios.
  Future<void> seguirEnVivo() async {
    final puente = _puente;
    final resolver = _proveedorId;
    final solicitud = int.tryParse(solicitudId);
    if (puente == null || resolver == null || solicitud == null) return;
    try {
      final proveedor = await resolver();
      if (proveedor == null || isClosed || _enVivo != null) return;
      _conversacion = proveedor;
      _enVivo = puente.mensajesNuevos.listen(
        (e) => _alMensajeEnVivo(solicitud, e),
      );
      await puente.seguirConversacion(solicitud, proveedor);
    } on Object {
      // Sin socket: queda el refresco por el bus.
    }
  }

  void _alMensajeEnVivo(int solicitud, Map<String, dynamic> evento) {
    if (isClosed || evento['solicitud_id'] != solicitud) return;
    final crudo = evento['mensaje'];
    if (crudo is! Map) return;
    final json = Map<String, dynamic>.from(crudo);
    final base = _repositorio.mensajeDeEvento(json);
    if (base == null) return;
    // `propio` llega siempre en falso: es mío si lo escribió el cliente.
    final propio = json['autor_rol'] == 'cliente';
    // `puede_reportar` también llega verdadero para el autor: no se reporta
    // lo propio.
    final mensaje = base.copiarCon(
      propio: propio,
      puedeReportar: base.puedeReportar && !propio,
    );
    if (state.mensajes.any((m) => m.id == mensaje.id)) return;
    final todos = [...state.mensajes, mensaje]
      ..sort((a, b) => a.creadoEn.compareTo(b.creadoEn));
    emit(state.copiarCon(mensajes: todos));
    if (!mensaje.propio) {
      unawaited(_marcarLeidos(mensaje.id));
    }
  }

  @override
  Future<void> close() async {
    await _enVivo?.cancel();
    final p = _conversacion;
    final solicitud = int.tryParse(solicitudId);
    if (p != null && solicitud != null) {
      await _puente?.dejarConversacion(solicitud, p);
    }
    return super.close();
  }

  /// Clave del mensaje que se está enviando: un reintento tras perder la
  /// respuesta crea un solo mensaje.
  String? _claveActual;
  String? _textoActual;
  Uint8List? _bytesActuales;
  String? _claveFoto;

  Future<void> cargar() async {
    if (state.fase != FaseChat.lista) {
      emit(state.copiarCon(fase: FaseChat.cargando));
    }
    await _leer();
  }

  /// Vuelve a leer los mensajes nuevos (el bus de cambios y deslizar para actualizar).
  Future<void> actualizar() => _leer();

  Future<void> _leer() async {
    if (isClosed || _leyendo) return;
    _leyendo = true;
    try {
      // La primera lectura trae los últimos mensajes (`antes=0`); después,
      // solo los posteriores al cursor.
      final primera = state.cursor == null;
      final pagina = await _repositorio.mensajes(
        solicitudId,
        despues: state.cursor,
        antes: primera ? '0' : null,
      );
      if (isClosed) return;
      final conocidos = {for (final m in state.mensajes) m.id};
      final nuevos = [
        for (final m in pagina.mensajes)
          if (!conocidos.contains(m.id)) m,
      ];
      emit(
        state.copiarCon(
          fase: FaseChat.lista,
          mensajes: [...state.mensajes, ...nuevos],
          cursor: pagina.cursor,
          soloLectura: pagina.soloLectura,
          moderacion: pagina.moderacion,
          sinConexion: false,
          cursorAntes: primera ? () => pagina.cursorAntes : null,
        ),
      );
      final cursor = pagina.cursor;
      if (nuevos.any((m) => !m.propio) && cursor != null) {
        unawaited(_marcarLeidos(cursor));
      }
    } on Object catch (e) {
      if (isClosed) return;
      emit(
        state.copiarCon(
          fase: state.fase == FaseChat.lista ? FaseChat.lista : FaseChat.error,
          sinConexion: e is SinConexion,
        ),
      );
    } finally {
      _leyendo = false;
    }
  }

  /// Marca el mensaje [id] como reportado por mí (el servidor lo confirmó).
  void marcarReportado(String id) => emit(
    state.copiarCon(
      mensajes: [
        for (final m in state.mensajes)
          if (m.id == id) m.copiarCon(reportadoPorMi: true) else m,
      ],
    ),
  );

  /// Al llegar arriba del chat: trae los mensajes más viejos y los antepone.
  /// Sirve también de «Reintentar» tras un error.
  Future<void> cargarAnteriores() async {
    final antes = state.cursorAntes;
    if (antes == null ||
        state.cargandoAnteriores ||
        state.fase != FaseChat.lista) {
      return;
    }
    emit(state.copiarCon(cargandoAnteriores: true, errorAnteriores: false));
    try {
      final pagina = await _repositorio.mensajes(solicitudId, antes: antes);
      if (isClosed) return;
      final conocidos = {for (final m in state.mensajes) m.id};
      emit(
        state.copiarCon(
          mensajes: [
            for (final m in pagina.mensajes)
              if (!conocidos.contains(m.id)) m,
            ...state.mensajes,
          ],
          cursorAntes: () => pagina.cursorAntes,
          cargandoAnteriores: false,
        ),
      );
    } on Object {
      if (!isClosed) {
        emit(state.copiarCon(cargandoAnteriores: false, errorAnteriores: true));
      }
    }
  }

  Future<void> _marcarLeidos(String cursor) async {
    try {
      await _repositorio.marcarLeidos(solicitudId, cursor);
    } on Object {
      // Marcar como leído es un extra: se reintenta con la próxima lectura.
    }
  }

  /// Envía [texto]. Devuelve `true` si el servidor lo confirmó; con `false`
  /// el campo conserva lo escrito para reintentar.
  Future<bool> enviar(String texto) async {
    final limpio = texto.trim();
    if (limpio.isEmpty || state.enviando || state.soloLectura) return false;
    // Reintentar el mismo texto reutiliza la clave; otro texto, una nueva.
    if (_textoActual != limpio) {
      _textoActual = limpio;
      _claveActual = _uuid.v4();
    }
    emit(state.copiarCon(enviando: true, pendiente: limpio, fallo: null));
    try {
      final mensaje = await _repositorio.enviarMensaje(
        solicitudId,
        texto: limpio,
        claveCliente: _claveActual!,
      );
      if (isClosed) return true;
      _textoActual = null;
      _claveActual = null;
      final conocidos = {for (final m in state.mensajes) m.id};
      emit(
        state.copiarCon(
          enviando: false,
          pendiente: null,
          mensajes: conocidos.contains(mensaje.id)
              ? state.mensajes
              : [...state.mensajes, mensaje],
          // El cursor no avanza: la próxima lectura trae lo que el operador
          // escribió antes de este mensaje, y los repetidos se descartan.
        ),
      );
      return true;
    } on ChatCerrado {
      if (!isClosed) {
        emit(
          state.copiarCon(
            enviando: false,
            pendiente: null,
            soloLectura: true,
            fallo: FalloMensaje.cerrado,
          ),
        );
        // El servidor cambió el chat (cierre o bloqueo): se vuelve a leer su
        // estado.
        unawaited(_leer());
      }
    } on SinConexion {
      if (!isClosed) {
        emit(
          state.copiarCon(
            enviando: false,
            pendiente: null,
            fallo: FalloMensaje.sinConexion,
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          state.copiarCon(
            enviando: false,
            pendiente: null,
            fallo: FalloMensaje.desconocido,
          ),
        );
      }
    }
    return false;
  }

  /// Envía una foto ya comprimida a menos de 300 KB. Un reintento con los
  /// mismos bytes reutiliza la clave: el servidor devuelve el mismo mensaje.
  Future<bool> enviarFoto(Uint8List bytes, {String? pie}) async {
    if (state.enviando || state.soloLectura) return false;
    if (!identical(_bytesActuales, bytes)) {
      _bytesActuales = bytes;
      _claveFoto = _uuid.v4();
    }
    emit(state.copiarCon(enviando: true, fallo: null));
    try {
      final mensaje = await _repositorio.enviarFoto(
        solicitudId,
        bytes: bytes,
        claveCliente: _claveFoto!,
        pie: pie,
      );
      if (isClosed) return true;
      _bytesActuales = null;
      _claveFoto = null;
      final conocidos = {for (final m in state.mensajes) m.id};
      emit(
        state.copiarCon(
          enviando: false,
          mensajes: conocidos.contains(mensaje.id)
              ? state.mensajes
              : [...state.mensajes, mensaje],
        ),
      );
      return true;
    } on ChatCerrado {
      if (!isClosed) {
        emit(
          state.copiarCon(
            enviando: false,
            soloLectura: true,
            fallo: FalloMensaje.cerrado,
          ),
        );
        // El servidor cambió el chat (cierre o bloqueo): se vuelve a leer su
        // estado.
        unawaited(_leer());
      }
    } on SinConexion {
      if (!isClosed) {
        emit(state.copiarCon(enviando: false, fallo: FalloMensaje.sinConexion));
      }
    } on Object {
      if (!isClosed) {
        emit(state.copiarCon(enviando: false, fallo: FalloMensaje.desconocido));
      }
    }
    return false;
  }
}
