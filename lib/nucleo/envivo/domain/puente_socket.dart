import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../notificaciones/domain/bus_de_cambios.dart';
import 'canal_en_vivo.dart';

/// Une el [CanalEnVivo] con el [BusDeCambios]: al iniciar sesión se conecta y
/// escucha `private-usuario.{id}`; cada `solicitud.cambio` se publica en el
/// bus (las pantallas releen por la API), cada `avisos.retirados` (el servidor
/// quitó los avisos de una solicitud que ya no está disponible) se publica
/// aparte para que la bandeja y las alertas en cola se pongan al día y, al reconectar tras una caída
/// o si la primera conexión llegó tarde, avisa que se relea todo porque los
/// eventos perdidos no se reponen.
///
/// Nunca falla: sin configuración o sin red no hace nada.
class PuenteSocket {
  PuenteSocket({
    required CanalEnVivo canal,
    required BusDeCambios bus,
    required Future<int?> Function() idDeUsuario,
    DateTime Function()? reloj,
    this.margenDeArranque = const Duration(seconds: 5),
  }) : _canal = canal,
       _bus = bus,
       _idDeUsuario = idDeUsuario,
       _reloj = reloj ?? DateTime.now;

  final CanalEnVivo _canal;
  final BusDeCambios _bus;
  final Future<int?> Function() _idDeUsuario;
  StreamSubscription<EventoEnVivo>? _eventos;
  StreamSubscription<EstadoCanal>? _estados;
  String? _canalUsuario;
  final DateTime Function() _reloj;

  /// Una primera conexión más lenta que esto (o tras un intento fallido) es
  /// tardía: las pantallas ya leyeron sin el socket y pudieron perderse algo.
  final Duration margenDeArranque;
  DateTime? _inicio;

  /// Al conectar hay que pedir la relectura.
  var _releer = false;

  /// `true` con el socket conectado: la consulta periódica puede espaciarse
  /// (nunca apagarse).
  final conectado = ValueNotifier<bool>(false);

  Future<void> iniciar() async {
    if (!_canal.habilitado || _eventos != null) return;
    _inicio = _reloj();
    _eventos = _canal.eventos.listen(_alEvento);
    _estados = _canal.estados.listen(_alEstado);
    await _preparar();
  }

  /// Obtiene el canal de la cuenta, lo suscribe y conecta. Sin id o sin red
  /// no hace nada (queda la consulta periódica) y se reintenta al volver a
  /// primer plano.
  Future<void> _preparar() async {
    try {
      final id = await _idDeUsuario();
      if (id == null || _eventos == null) {
        if (kDebugMode) debugPrint('[envivo] sin id de usuario; sin socket');
        return;
      }
      _canalUsuario = 'private-usuario.$id';
      await _canal.suscribir(_canalUsuario!);
      await _canal.conectar();
    } on Object catch (e) {
      if (kDebugMode) {
        debugPrint('[envivo] no se pudo preparar el canal (${e.runtimeType})');
      }
    }
  }

  /// Suscripción por solicitud (`private-solicitud.{id}`), lista para quien
  /// la necesite.
  Future<void> seguirSolicitud(int id) =>
      _canal.suscribir('private-solicitud.$id');
  Future<void> dejarSolicitud(int id) =>
      _canal.desuscribir('private-solicitud.$id');

  final _mensajes = StreamController<Map<String, dynamic>>.broadcast();

  /// Mensajes nuevos (`mensaje.nuevo`) de las conversaciones que se siguen:
  /// el JSON crudo `{solicitud_id, mensaje}`. Cada app lo mapea con su
  /// propio mapeo; `propio` llega siempre en `false` (se deduce por
  /// `autor_rol`).
  Stream<Map<String, dynamic>> get mensajesNuevos => _mensajes.stream;

  /// Conversación de una solicitud adjudicada
  /// (`private-conversacion.{solicitud}.{proveedor}`). No falla.
  Future<void> seguirConversacion(int solicitudId, int proveedorId) async {
    try {
      await _canal.suscribir('private-conversacion.$solicitudId.$proveedorId');
    } on Object {
      // Sin socket queda el refresco por el bus.
    }
  }

  Future<void> dejarConversacion(int solicitudId, int proveedorId) async {
    try {
      await _canal.desuscribir(
        'private-conversacion.$solicitudId.$proveedorId',
      );
    } on Object {
      // Nada que deshacer.
    }
  }

  /// La app volvió a primer plano: si el socket quedó caído, reconecta.
  Future<void> alVolverAPrimerPlano() async {
    if (_eventos == null) return;
    if (_canalUsuario == null) {
      await _preparar();
      return;
    }
    if (_canal.estado == EstadoCanal.caido) await _canal.conectar();
  }

  void _alEstado(EstadoCanal e) {
    final ahora = e == EstadoCanal.conectado;
    if (ahora) {
      final inicio = _inicio;
      final tarde =
          inicio != null && _reloj().difference(inicio) > margenDeArranque;
      if (_releer || tarde) _bus.publicarPrimerPlano();
      _inicio = null;
      _releer = false;
    } else if (e == EstadoCanal.caido) {
      _releer = true;
    }
    conectado.value = ahora;
  }

  void _alEvento(EventoEnVivo e) {
    if (e.evento == 'mensaje.nuevo') {
      if (e.datos['mensaje'] is Map) _mensajes.add(e.datos);
      return;
    }
    if (e.evento == 'cuenta.actualizada') {
      _bus.publicarCuentaActualizada();
      return;
    }
    if (e.evento == 'avisos.retirados') {
      final id = e.datos['solicitud_id'];
      if (id is int) _bus.publicarAvisosRetirados(id);
      return;
    }
    if (e.evento != 'solicitud.cambio') return;
    final id = e.datos['solicitud_id'];
    if (id is! int) return;
    final tipo = e.datos['tipo'] as String?;
    if (tipo == 'mensaje_nuevo') {
      _bus.publicarMensaje(id, fuente: FuenteDeCambio.socket);
      return;
    }
    _bus.publicarCambio(
      id,
      fuente: FuenteDeCambio.socket,
      estado: e.datos['estado'] as String?,
      tipoDeAviso: tipo,
    );
  }

  /// Cierre de sesión o de cuenta: desuscribe y cierra.
  Future<void> detener() async {
    // Sin esperar: la cancelación de un stream broadcast puede no completar.
    unawaited(_eventos?.cancel());
    unawaited(_estados?.cancel());
    _eventos = null;
    _estados = null;
    final c = _canalUsuario;
    _canalUsuario = null;
    if (c != null) await _canal.desuscribir(c);
    await _canal.cerrar();
    conectado.value = false;
    _inicio = null;
    _releer = false;
  }
}
