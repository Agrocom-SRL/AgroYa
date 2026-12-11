import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/moderacion/domain/moderacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';

class ChatEstado {
  const ChatEstado({
    this.cargando = true,
    this.mensajes = const [],
    this.soloLectura = false,
    this.enviando = false,
    this.pendiente,
    this.aviso,
    this.sinRed = false,
    this.cursorAntes,
    this.cargandoAntes = false,
    this.errorAntes = false,
    this.fallaCarga = false,
    this.fotoPendiente,
    this.moderacion = const EstadoModeracionChat(),
  });

  /// Lo que el servidor permite reportar y bloquear, y si el chat cerró por
  /// un bloqueo.
  final EstadoModeracionChat moderacion;
  final bool cargando;

  /// El `antes` de los mensajes más viejos aún por traer; `null` si ya se
  /// llegó al principio del chat.
  final int? cursorAntes;
  final bool cargandoAntes;
  final bool errorAntes;

  /// La primera carga falló (sin red o rechazada): la pantalla ofrece
  /// «Vuelve a intentarlo» en lugar del chat vacío.
  final bool fallaCarga;

  /// Foto que viaja al servidor: se ve como burbuja «Enviando…».
  final Uint8List? fotoPendiente;
  final List<MensajeChat> mensajes;
  final bool soloLectura;
  final bool enviando;

  /// Texto que viaja al servidor: se ve como burbuja «Enviando…».
  final String? pendiente;
  final String? aviso;
  final bool sinRed;

  ChatEstado copiarCon({
    bool? cargando,
    List<MensajeChat>? mensajes,
    bool? soloLectura,
    bool? enviando,
    String? Function()? pendiente,
    String? Function()? aviso,
    bool? sinRed,
    int? Function()? cursorAntes,
    bool? cargandoAntes,
    bool? errorAntes,
    bool? fallaCarga,
    Uint8List? Function()? fotoPendiente,
    EstadoModeracionChat? moderacion,
  }) => ChatEstado(
    cargando: cargando ?? this.cargando,
    mensajes: mensajes ?? this.mensajes,
    soloLectura: soloLectura ?? this.soloLectura,
    enviando: enviando ?? this.enviando,
    pendiente: pendiente != null ? pendiente() : this.pendiente,
    aviso: aviso != null ? aviso() : this.aviso,
    sinRed: sinRed ?? this.sinRed,
    cursorAntes: cursorAntes != null ? cursorAntes() : this.cursorAntes,
    cargandoAntes: cargandoAntes ?? this.cargandoAntes,
    errorAntes: errorAntes ?? this.errorAntes,
    fallaCarga: fallaCarga ?? this.fallaCarga,
    fotoPendiente: fotoPendiente != null ? fotoPendiente() : this.fotoPendiente,
    moderacion: moderacion ?? this.moderacion,
  );
}

/// Chat con el cliente de una solicitud adjudicada. Mensajes de texto; se
/// actualiza cuando el bus de cambios avisa de un mensaje nuevo o la app
/// vuelve a primer plano (sin sondeo ni servicio en segundo plano). El texto pendiente conserva su
/// `uuid_cliente` entre reintentos: reenviar no duplica el mensaje.
class ChatCubit extends Cubit<ChatEstado> {
  ChatCubit(
    this._repositorio,
    this.solicitudId,
    this._l10n, {
    Uuid? uuid,
    PuenteSocket? puente,
    Future<int?> Function()? proveedorId,
  }) : _uuid = uuid ?? const Uuid(),
       _puente = puente,
       _proveedorId = proveedorId,
       super(const ChatEstado());

  final PuenteSocket? _puente;
  final Future<int?> Function()? _proveedorId;
  StreamSubscription<Map<String, dynamic>>? _enVivo;
  int? _conversacion;

  /// Se suscribe a la conversación por el socket (`mensaje.nuevo`). Sin
  /// puente o sin proveedor no hace nada: sigue el refresco por el bus.
  Future<void> seguirEnVivo() async {
    final puente = _puente;
    final resolver = _proveedorId;
    if (puente == null || resolver == null) return;
    try {
      final proveedor = await resolver();
      if (proveedor == null || isClosed || _enVivo != null) return;
      // El canal lleva el proveedor ADJUDICADO; `/api/proveedores/mi` devuelve
      // el proveedor de la cuenta (el titular, o la empresa si es operador),
      // el mismo que el servidor autoriza: coincide siempre.
      _conversacion = proveedor;
      _enVivo = puente.mensajesNuevos.listen(_alMensajeEnVivo);
      await puente.seguirConversacion(solicitudId, proveedor);
    } on Object {
      // Sin socket: queda el refresco por el bus.
    }
  }

  void _alMensajeEnVivo(Map<String, dynamic> evento) {
    if (isClosed || evento['solicitud_id'] != solicitudId) return;
    final crudo = evento['mensaje'];
    if (crudo is! Map) return;
    final json = Map<String, dynamic>.from(crudo);
    final base = _repositorio.mensajeDeEvento(json);
    if (base == null) return;
    // `propio` llega siempre en falso: es mío si lo escribió el proveedor.
    final propio = json['autor_rol'] == 'proveedor';
    // `puede_reportar` también llega verdadero para el autor: no se reporta
    // lo propio.
    final mensaje = base.copiarCon(
      propio: propio,
      puedeReportar: base.puedeReportar && !propio,
    );
    final uuid = json['uuid_cliente'];
    // El eco de mi propio envío (mismo `uuid_cliente`) reemplaza a la burbuja
    // «Enviando…»: no se muestran las dos.
    final esEco = uuid is String && uuid.isNotEmpty && uuid == _claveEnVuelo;
    if (state.mensajes.any(
      (m) => m.id == mensaje.id || (esEco && m.uuidCliente == uuid),
    )) {
      return;
    }
    final todos = [...state.mensajes, mensaje]
      ..sort((a, b) => a.creadoEn.compareTo(b.creadoEn));
    emit(
      state.copiarCon(
        mensajes: todos,
        pendiente: esEco && _textoEnVuelo != null ? () => null : null,
        fotoPendiente: esEco && _bytesEnVuelo != null ? () => null : null,
      ),
    );
    if (!mensaje.propio && mensaje.tipo != TipoMensajeChat.sistema) {
      unawaited(
        _repositorio
            .marcarLeidos(solicitudId, hasta: mensaje.id)
            .catchError((Object _) {}),
      );
    }
  }

  @override
  Future<void> close() async {
    await _enVivo?.cancel();
    final p = _conversacion;
    if (p != null) await _puente?.dejarConversacion(solicitudId, p);
    return super.close();
  }

  final AppLocalizations _l10n;
  final MensajesRepositorio _repositorio;
  final int solicitudId;
  final Uuid _uuid;
  String? _claveEnVuelo;
  String? _textoEnVuelo;
  Uint8List? _bytesEnVuelo;

  /// Ya se trajeron mensajes más viejos que la ventana de los últimos: el
  /// sondeo deja de tocar el cursor del principio.
  bool _cargoViejos = false;

  Future<void> iniciar() => _actualizar();

  /// Vuelve a leer los últimos mensajes cuando el bus avisa de uno nuevo.
  Future<void> refrescar() => _actualizar();

  Future<void> _actualizar() async {
    try {
      // Siempre la ventana de los últimos: refresca lo leído y trae lo
      // nuevo; los más viejos ya cargados se conservan.
      final pagina = await _repositorio.leer(solicitudId, antes: 0);
      if (isClosed) return;
      final primero = pagina.mensajes.firstOrNull;
      final viejos = primero == null
          ? state.mensajes
          : [
              for (final m in state.mensajes)
                if (m.id < primero.id) m,
            ];
      emit(
        state.copiarCon(
          cargando: false,
          fallaCarga: false,
          mensajes: [...viejos, ...pagina.mensajes],
          soloLectura: pagina.soloLectura,
          moderacion: pagina.moderacion,
          sinRed: false,
          cursorAntes: _cargoViejos ? null : () => pagina.cursorAntes,
        ),
      );
      final ultimoAjeno = pagina.mensajes
          .where((m) => !m.propio && m.tipo != TipoMensajeChat.sistema)
          .lastOrNull;
      if (ultimoAjeno != null && !ultimoAjeno.leido) {
        unawaited(
          _repositorio
              .marcarLeidos(solicitudId, hasta: ultimoAjeno.id)
              .catchError((Object _) {}),
        );
      }
    } on SinConexion {
      if (!isClosed) {
        emit(state.copiarCon(cargando: false, sinRed: true, fallaCarga: true));
      }
    } on OperacionRechazada catch (e) {
      if (!isClosed) {
        emit(
          state.copiarCon(
            cargando: false,
            fallaCarga: true,
            aviso: () => e.mensaje,
          ),
        );
      }
    }
  }

  /// Marca el mensaje [id] como reportado por mí (el servidor lo confirmó).
  void marcarReportado(int id) => emit(
    state.copiarCon(
      mensajes: [
        for (final m in state.mensajes)
          if (m.id == id) m.copiarCon(reportadoPorMi: true) else m,
      ],
    ),
  );

  /// Al llegar arriba del chat: trae los mensajes más viejos y los antepone
  /// (la lista va al revés, así que la posición de lectura no salta). Sirve
  /// también de «Reintentar» tras un error.
  Future<void> cargarAnteriores() async {
    final antes = state.cursorAntes;
    if (antes == null || state.cargandoAntes || state.cargando) return;
    emit(state.copiarCon(cargandoAntes: true, errorAntes: false));
    try {
      final pagina = await _repositorio.leer(solicitudId, antes: antes);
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
          cargandoAntes: false,
        ),
      );
    } on Object {
      if (!isClosed) {
        emit(state.copiarCon(cargandoAntes: false, errorAntes: true));
      }
    }
  }

  /// Devuelve `true` si el mensaje quedó enviado (la pantalla vacía el
  /// campo); `false` conserva lo escrito.
  Future<bool> enviar(String texto) async {
    final limpio = texto.trim();
    if (limpio.isEmpty || state.enviando) return false;
    // Un texto distinto es un mensaje nuevo; el mismo reintenta con su clave.
    if (_textoEnVuelo != limpio) {
      _claveEnVuelo = null;
      _textoEnVuelo = limpio;
    }
    final clave = _claveEnVuelo ??= _uuid.v4();
    emit(
      state.copiarCon(
        enviando: true,
        pendiente: () => limpio,
        aviso: () => null,
      ),
    );
    try {
      await _repositorio.enviar(solicitudId, uuidCliente: clave, texto: limpio);
      _claveEnVuelo = null;
      _textoEnVuelo = null;
      if (isClosed) return true;
      emit(state.copiarCon(enviando: false, pendiente: () => null));
      await _actualizar();
      return true;
    } on SinConexion {
      if (!isClosed) {
        emit(
          state.copiarCon(
            enviando: false,
            pendiente: () => null,
            aviso: () => _l10n.proveedorNegociacionSinConexionMensajeSigue,
          ),
        );
      }
      return false;
    } on OperacionRechazada catch (e) {
      _claveEnVuelo = null;
      _textoEnVuelo = null;
      if (!isClosed) {
        emit(
          state.copiarCon(
            enviando: false,
            pendiente: () => null,
            soloLectura: e.motivo == 'chat_cerrado' ? true : null,
            aviso: () =>
                e.motivo == 'chat_cerrado' ? _l10n.chatFalloCerrado : e.mensaje,
          ),
        );
        // El servidor cambió el chat (cierre o bloqueo): se vuelve a leer.
        if (e.motivo == 'chat_cerrado') unawaited(_actualizar());
      }
      return false;
    }
  }

  /// Envía una foto ya comprimida a menos de 300 KB. Un reintento con los
  /// mismos bytes reutiliza el `uuid_cliente`: el servidor devuelve el mismo
  /// mensaje y no se duplica. Devuelve `true` si quedó enviada.
  Future<bool> enviarFoto(Uint8List bytes, {String? pie}) async {
    if (state.enviando || state.soloLectura) return false;
    if (!identical(_bytesEnVuelo, bytes)) {
      _bytesEnVuelo = bytes;
      _claveEnVuelo = _uuid.v4();
      _textoEnVuelo = null;
    }
    final clave = _claveEnVuelo!;
    emit(
      state.copiarCon(
        enviando: true,
        fotoPendiente: () => bytes,
        aviso: () => null,
      ),
    );
    try {
      final enviado = await _repositorio.enviarFoto(
        solicitudId,
        uuidCliente: clave,
        bytes: bytes,
        pie: pie,
      );
      _claveEnVuelo = null;
      _bytesEnVuelo = null;
      if (isClosed) return true;
      final yaEsta = state.mensajes.any(
        (m) => m.id == enviado.id || m.uuidCliente == enviado.uuidCliente,
      );
      emit(
        state.copiarCon(
          enviando: false,
          fotoPendiente: () => null,
          mensajes: yaEsta ? state.mensajes : [...state.mensajes, enviado],
        ),
      );
      return true;
    } on SinConexion {
      // Se conservan bytes y clave: reintentar no duplica.
      if (!isClosed) {
        emit(
          state.copiarCon(
            enviando: false,
            fotoPendiente: () => null,
            aviso: () => _l10n.chatFalloFoto,
          ),
        );
      }
      return false;
    } on OperacionRechazada catch (e) {
      _claveEnVuelo = null;
      _bytesEnVuelo = null;
      if (!isClosed) {
        emit(
          state.copiarCon(
            enviando: false,
            fotoPendiente: () => null,
            soloLectura: e.motivo == 'chat_cerrado' ? true : null,
            aviso: () =>
                e.motivo == 'chat_cerrado' ? _l10n.chatFalloCerrado : e.mensaje,
          ),
        );
        if (e.motivo == 'chat_cerrado') unawaited(_actualizar());
      }
      return false;
    }
  }
}
