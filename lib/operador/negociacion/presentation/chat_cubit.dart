import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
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
  });

  final bool cargando;

  /// El `antes` de los mensajes más viejos aún por traer; `null` si ya se
  /// llegó al principio del chat.
  final int? cursorAntes;
  final bool cargandoAntes;
  final bool errorAntes;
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
  );
}

/// Chat con el cliente de una solicitud adjudicada. Mensajes de texto; se
/// actualiza cada pocos segundos mientras la pantalla está abierta (sin
/// servicio en segundo plano). El texto pendiente conserva su
/// `uuid_cliente` entre reintentos: reenviar no duplica el mensaje.
class ChatCubit extends Cubit<ChatEstado> {
  ChatCubit(
    this._repositorio,
    this.solicitudId,
    this._l10n, {
    Uuid? uuid,
    this.intervalo = const Duration(seconds: 8),
  }) : _uuid = uuid ?? const Uuid(),
       super(const ChatEstado());

  final AppLocalizations _l10n;
  final MensajesRepositorio _repositorio;
  final int solicitudId;
  final Uuid _uuid;
  final Duration intervalo;
  Timer? _reloj;
  String? _claveEnVuelo;
  String? _textoEnVuelo;

  /// Ya se trajeron mensajes más viejos que la ventana de los últimos: el
  /// sondeo deja de tocar el cursor del principio.
  bool _cargoViejos = false;

  Future<void> iniciar() async {
    await _actualizar();
    _reloj?.cancel();
    _reloj = Timer.periodic(intervalo, (_) => _actualizar());
  }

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
          mensajes: [...viejos, ...pagina.mensajes],
          soloLectura: pagina.soloLectura,
          sinRed: false,
          cursorAntes: _cargoViejos ? null : () => pagina.cursorAntes,
        ),
      );
      final ultimoAjeno = pagina.mensajes.where((m) => !m.propio).lastOrNull;
      if (ultimoAjeno != null && !ultimoAjeno.leido) {
        unawaited(
          _repositorio
              .marcarLeidos(solicitudId, hasta: ultimoAjeno.id)
              .catchError((Object _) {}),
        );
      }
    } on SinConexion {
      if (!isClosed) emit(state.copiarCon(cargando: false, sinRed: true));
    } on OperacionRechazada catch (e) {
      if (!isClosed) {
        emit(state.copiarCon(cargando: false, aviso: () => e.mensaje));
      }
    }
  }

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
            aviso: () => e.mensaje,
          ),
        );
      }
      return false;
    }
  }

  @override
  Future<void> close() {
    _reloj?.cancel();
    return super.close();
  }
}
