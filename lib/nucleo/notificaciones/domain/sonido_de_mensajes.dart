import 'dart:async';

import 'bus_de_cambios.dart';

/// Reproduce el sonido de un mensaje de chat con la app al frente.
abstract interface class SonidoDeAviso {
  /// Suena `agroya_mensaje` una vez. No lanza: sin audio no pasa nada.
  Future<void> sonarMensaje();
}

/// Sin sonido: pruebas y producción sin plataforma.
class SonidoDeAvisoSilencioso implements SonidoDeAviso {
  const SonidoDeAvisoSilencioso();

  @override
  Future<void> sonarMensaje() async {}
}

/// Hace sonar `agroya_mensaje` cuando llega un mensaje de chat y esa
/// conversación **no** está abierta; si está abierta, la persona ya lo ve y no
/// suena. Escucha el [BusDeCambios], así que le da igual por dónde llegó el
/// mensaje: el evento en vivo `solicitud.cambio` (`mensaje_nuevo`), el push
/// con la app abierta o la consulta de la bandeja. Un mismo mensaje que llega
/// por dos fuentes suena una sola vez ([ventana]).
///
/// La notificación del sistema del mismo mensaje se presenta muda con la app
/// al frente (el presentador de avisos), para que no suene dos veces.
class SonidoDeMensajes {
  SonidoDeMensajes({
    required BusDeCambios bus,
    required SonidoDeAviso sonido,
    DateTime Function()? reloj,
    this.ventana = const Duration(seconds: 8),
  }) : _bus = bus,
       _sonido = sonido,
       _reloj = reloj ?? DateTime.now {
    _suscripcion = _bus.cambios.listen(_alCambio);
  }

  final BusDeCambios _bus;
  final SonidoDeAviso _sonido;
  final DateTime Function() _reloj;
  final Duration ventana;
  final _ultimo = <int, DateTime>{};
  StreamSubscription<CambioDeSolicitud>? _suscripcion;

  void _alCambio(CambioDeSolicitud c) {
    if (!c.esMensaje) return;
    if (_bus.chatAbierto.value == c.solicitudId) return;
    final ahora = _reloj();
    final antes = _ultimo[c.solicitudId];
    if (antes != null && ahora.difference(antes) < ventana) return;
    _ultimo[c.solicitudId] = ahora;
    unawaited(_sonido.sonarMensaje());
  }

  Future<void> cerrar() async => _suscripcion?.cancel();
}
