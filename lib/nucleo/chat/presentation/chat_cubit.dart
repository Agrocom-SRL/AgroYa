import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/moderacion/domain/moderacion.dart';

enum FaseChat { cargando, lista, error }

/// Por qué no salió un mensaje. [rechazado] trae el texto del servidor en
/// `ChatEstado.motivoFallo`.
enum FalloMensaje { sinConexion, cerrado, rechazado, desconocido }

class ChatEstado {
  const ChatEstado({
    required this.fase,
    this.mensajes = const [],
    this.soloLectura = false,
    this.enviando = false,
    this.pendiente,
    this.fotoPendiente,
    this.fallo,
    this.motivoFallo,
    this.sinConexion = false,
    this.cursorAntes,
    this.cargandoAnteriores = false,
    this.errorAnteriores = false,
    this.moderacion = const EstadoModeracionChat(),
  });

  final FaseChat fase;
  final List<MensajeChat> mensajes;

  /// El plazo del chat cerró (o lo cerró un bloqueo): se lee, no se escribe.
  final bool soloLectura;
  final bool enviando;

  /// Texto que viaja al servidor: la pantalla lo muestra como una burbuja
  /// «Enviando…» al final de la lista.
  final String? pendiente;

  /// Foto que viaja al servidor, también como burbuja «Enviando…».
  final Uint8List? fotoPendiente;
  final FalloMensaje? fallo;

  /// El texto del servidor cuando rechazó el envío ([FalloMensaje.rechazado]).
  final String? motivoFallo;

  /// La última lectura falló por falta de red.
  final bool sinConexion;

  /// El `antes` de los mensajes más viejos aún por traer; `null` si ya se
  /// llegó al principio del chat.
  final String? cursorAntes;
  final bool cargandoAnteriores;
  final bool errorAnteriores;

  /// Lo que el servidor permite reportar y bloquear, y si el chat cerró por
  /// un bloqueo.
  final EstadoModeracionChat moderacion;

  ChatEstado copiarCon({
    FaseChat? fase,
    List<MensajeChat>? mensajes,
    bool? soloLectura,
    bool? enviando,
    Object? pendiente = _igual,
    Object? fotoPendiente = _igual,
    Object? fallo = _igual,
    Object? motivoFallo = _igual,
    bool? sinConexion,
    String? Function()? cursorAntes,
    bool? cargandoAnteriores,
    bool? errorAnteriores,
    EstadoModeracionChat? moderacion,
  }) => ChatEstado(
    fase: fase ?? this.fase,
    mensajes: mensajes ?? this.mensajes,
    soloLectura: soloLectura ?? this.soloLectura,
    enviando: enviando ?? this.enviando,
    pendiente: identical(pendiente, _igual)
        ? this.pendiente
        : pendiente as String?,
    fotoPendiente: identical(fotoPendiente, _igual)
        ? this.fotoPendiente
        : fotoPendiente as Uint8List?,
    fallo: identical(fallo, _igual) ? this.fallo : fallo as FalloMensaje?,
    motivoFallo: identical(motivoFallo, _igual)
        ? this.motivoFallo
        : motivoFallo as String?,
    sinConexion: sinConexion ?? this.sinConexion,
    cursorAntes: cursorAntes != null ? cursorAntes() : this.cursorAntes,
    cargandoAnteriores: cargandoAnteriores ?? this.cargandoAnteriores,
    errorAnteriores: errorAnteriores ?? this.errorAnteriores,
    moderacion: moderacion ?? this.moderacion,
  );
}

const _igual = Object();

/// Chat de un servicio adjudicado entre el cliente y su proveedor, el mismo
/// en las dos apps (ADR 0060, fase 7); [lado] dice de qué parte es la app.
///
/// Cada lectura trae la ventana de los últimos mensajes (`antes=0`): suma lo
/// nuevo y refresca lo ya leído (ocultos, reportes); los más viejos ya
/// cargados se conservan. Se vuelve a leer cuando el bus de cambios avisa o
/// la app vuelve a primer plano, y en vivo por el socket si hay puente. El
/// envío conserva su `uuid_cliente` entre reintentos: reenviar no duplica.
class ChatCubit extends Cubit<ChatEstado> {
  ChatCubit({
    required ChatRepositorio repositorio,
    required this.solicitudId,
    required this.lado,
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
  final LadoChat lado;
  final Uuid _uuid;
  final PuenteSocket? _puente;
  final Future<int?> Function()? _proveedorId;
  StreamSubscription<Map<String, dynamic>>? _enVivo;
  int? _conversacion;
  var _leyendo = false;

  /// Ya se trajeron mensajes más viejos que la ventana de los últimos: la
  /// relectura deja de tocar el cursor del principio.
  var _cargoViejos = false;

  /// Clave del envío en vuelo: un reintento tras perder la respuesta crea un
  /// solo mensaje.
  String? _claveEnVuelo;
  String? _textoEnVuelo;
  Uint8List? _bytesEnVuelo;

  int? get _solicitud => int.tryParse(solicitudId);

  /// Se suscribe a la conversación por el socket (`mensaje.nuevo`). Sin
  /// puente, sin proveedor adjudicado o sin socket no hace nada: sigue el
  /// refresco por el bus de cambios.
  Future<void> seguirEnVivo() async {
    final puente = _puente;
    final resolver = _proveedorId;
    final solicitud = _solicitud;
    if (puente == null || resolver == null || solicitud == null) return;
    try {
      // El canal lleva el proveedor ADJUDICADO: el cliente lo lee de la
      // solicitud y el proveedor, de su cuenta (el titular, o su proveedor si
      // es operador), el mismo que el servidor autoriza.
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
    // `propio` llega siempre en falso: es mío si lo escribió mi lado.
    final propio = json['autor_rol'] == lado.autorRol;
    // `puede_reportar` también llega verdadero para el autor: no se reporta
    // lo propio.
    final mensaje = base.copiarCon(
      propio: propio,
      puedeReportar: base.puedeReportar && !propio,
    );
    final clave = json['uuid_cliente'];
    // El eco de mi propio envío (mismo `uuid_cliente`) reemplaza a la burbuja
    // «Enviando…»: no se muestran las dos.
    final esEco = clave is String && clave.isNotEmpty && clave == _claveEnVuelo;
    if (state.mensajes.any(
      (m) => m.id == mensaje.id || (esEco && m.claveCliente == clave),
    )) {
      return;
    }
    final todos = [...state.mensajes, mensaje]
      ..sort((a, b) => a.creadoEn.compareTo(b.creadoEn));
    emit(
      state.copiarCon(
        mensajes: todos,
        pendiente: esEco && _textoEnVuelo != null ? null : _igual,
        fotoPendiente: esEco && _bytesEnVuelo != null ? null : _igual,
      ),
    );
    if (!mensaje.propio && mensaje.tipo != TipoMensajeChat.sistema) {
      unawaited(_marcarLeidos(mensaje.id));
    }
  }

  @override
  Future<void> close() async {
    await _enVivo?.cancel();
    final p = _conversacion;
    final solicitud = _solicitud;
    if (p != null && solicitud != null) {
      await _puente?.dejarConversacion(solicitud, p);
    }
    return super.close();
  }

  /// La primera lectura; tras un error, «Vuelve a intentarlo».
  Future<void> cargar() async {
    if (state.fase != FaseChat.lista) {
      emit(state.copiarCon(fase: FaseChat.cargando));
    }
    await _leer();
  }

  /// Vuelve a leer: el bus de cambios, deslizar para actualizar o tras
  /// reportar o bloquear.
  Future<void> actualizar() => _leer();

  Future<void> _leer() async {
    if (isClosed || _leyendo) return;
    _leyendo = true;
    try {
      final pagina = await _repositorio.mensajes(solicitudId, antes: '0');
      if (isClosed) return;
      final enPagina = {for (final m in pagina.mensajes) m.id};
      final primero = pagina.mensajes.firstOrNull;
      // Los más viejos ya cargados (los de antes de la ventana) se quedan.
      final viejos = [
        for (final m in state.mensajes)
          if (!enPagina.contains(m.id) &&
              primero != null &&
              !m.creadoEn.isAfter(primero.creadoEn))
            m,
      ];
      emit(
        state.copiarCon(
          fase: FaseChat.lista,
          mensajes: primero == null
              ? state.mensajes
              : [...viejos, ...pagina.mensajes],
          soloLectura: pagina.soloLectura,
          moderacion: pagina.moderacion,
          sinConexion: false,
          cursorAntes: _cargoViejos ? null : () => pagina.cursorAntes,
        ),
      );
      final ultimoAjeno = pagina.mensajes
          .where((m) => !m.propio && m.tipo != TipoMensajeChat.sistema)
          .lastOrNull;
      if (ultimoAjeno != null && !ultimoAjeno.leido) {
        unawaited(_marcarLeidos(ultimoAjeno.id));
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

  Future<void> _marcarLeidos(String hasta) async {
    try {
      await _repositorio.marcarLeidos(solicitudId, hasta);
    } on Object {
      // Marcar como leído es un extra: se reintenta con la próxima lectura.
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
      _cargoViejos = true;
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

  /// Envía [texto]. Devuelve `true` si el servidor lo confirmó; con `false`
  /// el campo conserva lo escrito para reintentar.
  Future<bool> enviar(String texto) async {
    final limpio = texto.trim();
    if (limpio.isEmpty || state.enviando || state.soloLectura) return false;
    // Reintentar el mismo texto reutiliza la clave; otro texto, una nueva.
    if (_textoEnVuelo != limpio) {
      _textoEnVuelo = limpio;
      _bytesEnVuelo = null;
      _claveEnVuelo = _uuid.v4();
    }
    emit(
      state.copiarCon(
        enviando: true,
        pendiente: limpio,
        fallo: null,
        motivoFallo: null,
      ),
    );
    try {
      final mensaje = await _repositorio.enviarMensaje(
        solicitudId,
        texto: limpio,
        claveCliente: _claveEnVuelo!,
      );
      _textoEnVuelo = null;
      _claveEnVuelo = null;
      if (isClosed) return true;
      emit(
        state.copiarCon(
          enviando: false,
          pendiente: null,
          mensajes: _conMensaje(mensaje),
        ),
      );
      return true;
    } on Object catch (e) {
      if (e is! SinConexion) {
        // Rechazado: un nuevo intento es un mensaje nuevo.
        _textoEnVuelo = null;
        _claveEnVuelo = null;
      }
      _alFallar(e, pendiente: null);
      return false;
    }
  }

  /// Envía una foto ya comprimida a menos de 300 KB. Un reintento con los
  /// mismos bytes reutiliza la clave: el servidor devuelve el mismo mensaje.
  Future<bool> enviarFoto(Uint8List bytes, {String? pie}) async {
    if (state.enviando || state.soloLectura) return false;
    if (!identical(_bytesEnVuelo, bytes)) {
      _bytesEnVuelo = bytes;
      _textoEnVuelo = null;
      _claveEnVuelo = _uuid.v4();
    }
    emit(
      state.copiarCon(
        enviando: true,
        fotoPendiente: bytes,
        fallo: null,
        motivoFallo: null,
      ),
    );
    try {
      final mensaje = await _repositorio.enviarFoto(
        solicitudId,
        bytes: bytes,
        claveCliente: _claveEnVuelo!,
        pie: pie,
      );
      _bytesEnVuelo = null;
      _claveEnVuelo = null;
      if (isClosed) return true;
      emit(
        state.copiarCon(
          enviando: false,
          fotoPendiente: null,
          mensajes: _conMensaje(mensaje),
        ),
      );
      return true;
    } on Object catch (e) {
      if (e is! SinConexion) {
        _bytesEnVuelo = null;
        _claveEnVuelo = null;
      }
      _alFallar(e, fotoPendiente: null);
      return false;
    }
  }

  /// La lista con [mensaje] al final, salvo que ya esté (llegó su eco en
  /// vivo o una relectura). El cursor no se toca: la próxima lectura trae lo
  /// que la otra parte escribió antes.
  List<MensajeChat> _conMensaje(MensajeChat mensaje) {
    final yaEsta = state.mensajes.any(
      (m) =>
          m.id == mensaje.id ||
          (mensaje.claveCliente != null &&
              m.claveCliente == mensaje.claveCliente),
    );
    return yaEsta ? state.mensajes : [...state.mensajes, mensaje];
  }

  void _alFallar(
    Object e, {
    Object? pendiente = _igual,
    Object? fotoPendiente = _igual,
  }) {
    if (isClosed) return;
    final cerrado =
        e is ChatCerrado ||
        (e is OperacionRechazada && e.motivo == 'chat_cerrado');
    emit(
      state.copiarCon(
        enviando: false,
        pendiente: pendiente,
        fotoPendiente: fotoPendiente,
        soloLectura: cerrado ? true : null,
        fallo: switch (e) {
          _ when cerrado => FalloMensaje.cerrado,
          SinConexion() => FalloMensaje.sinConexion,
          OperacionRechazada() => FalloMensaje.rechazado,
          _ => FalloMensaje.desconocido,
        },
        motivoFallo: !cerrado && e is OperacionRechazada ? e.mensaje : null,
      ),
    );
    // El servidor cambió el chat (cierre o bloqueo): se vuelve a leer su
    // estado.
    if (cerrado) unawaited(_leer());
  }
}
