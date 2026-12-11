import 'dart:async';

import 'package:flutter/widgets.dart';

import '../domain/bus_de_cambios.dart';
import '../domain/destino_aviso.dart';
import '../domain/fuente_de_push.dart';
import '../domain/manejador_de_push.dart';
import '../domain/sonido_de_mensajes.dart';
import '../notificador_local.dart';

/// Atiende el toque de una notificación del sistema: con la app abierta, en
/// segundo plano o lanzada desde la notificación. Va dentro de la navegación
/// (ya con sesión), así el destino se abre sobre la pantalla en que está la
/// persona. Sin [control] (demo y pruebas) no hace nada.
///
/// Con [fuentePush] y [bus] también atiende los push: con la app abierta
/// publican el cambio en el bus y, al tocarlos (en segundo plano o con la app
/// lanzada desde el push, una sola vez), abren el mismo destino que el aviso
/// local.
class EscuchaToquesNotificacion extends StatefulWidget {
  const EscuchaToquesNotificacion({
    required this.control,
    required this.alTocar,
    required this.child,
    this.fuentePush,
    this.bus,
    this.sonido,
    super.key,
  });

  final ControlNotificaciones? control;

  /// Abre el destino; se llama con la navegación ya montada.
  final void Function(DestinoAviso destino) alTocar;
  final Widget child;
  final FuenteDePush? fuentePush;
  final BusDeCambios? bus;

  /// Con él (y con [bus]), un mensaje de chat que llega con esa conversación
  /// cerrada hace sonar `agroya_mensaje`; con ella abierta no suena.
  final SonidoDeAviso? sonido;

  @override
  State<EscuchaToquesNotificacion> createState() =>
      _EscuchaToquesNotificacionState();
}

class _EscuchaToquesNotificacionState extends State<EscuchaToquesNotificacion> {
  StreamSubscription<String>? _suscripcion;
  StreamSubscription<DestinoAviso>? _suscripcionPush;
  ManejadorDePush? _manejador;
  SonidoDeMensajes? _sonidoDeMensajes;

  @override
  void initState() {
    super.initState();
    final fuente = widget.fuentePush;
    final bus = widget.bus;
    final sonido = widget.sonido;
    if (sonido != null && bus != null) {
      _sonidoDeMensajes = SonidoDeMensajes(bus: bus, sonido: sonido);
    }
    if (fuente != null && bus != null) {
      final manejador = _manejador = ManejadorDePush(fuente: fuente, bus: bus);
      _suscripcionPush = manejador.toques.listen(_abrir);
      unawaited(manejador.iniciar());
    }
    final control = widget.control;
    if (control == null) return;
    _suscripcion = control.toques.listen(_atender);
    unawaited(_arrancar(control));
  }

  Future<void> _arrancar(ControlNotificaciones control) async {
    try {
      await control.iniciar();
      final carga = await control.cargaDeLanzamiento();
      if (carga != null) _atender(carga);
    } on Object {
      // Una falla del plugin no debe impedir usar la app.
    }
  }

  void _atender(String carga) {
    _abrir(DestinoAviso.deCarga(carga));
  }

  void _abrir(DestinoAviso? destino) {
    if (destino == null || !mounted) return;
    widget.alTocar(destino);
  }

  @override
  void dispose() {
    unawaited(_suscripcion?.cancel());
    unawaited(_suscripcionPush?.cancel());
    unawaited(_manejador?.detener());
    unawaited(_sonidoDeMensajes?.cerrar());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
