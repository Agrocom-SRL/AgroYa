import 'dart:async';

import 'package:flutter/widgets.dart';

import '../domain/destino_aviso.dart';
import '../notificador_local.dart';

/// Atiende el toque de una notificación del sistema: con la app abierta, en
/// segundo plano o lanzada desde la notificación. Va dentro de la navegación
/// (ya con sesión), así el destino se abre sobre la pantalla en que está la
/// persona. Sin [control] (demo y pruebas) no hace nada.
class EscuchaToquesNotificacion extends StatefulWidget {
  const EscuchaToquesNotificacion({
    required this.control,
    required this.alTocar,
    required this.child,
    super.key,
  });

  final ControlNotificaciones? control;

  /// Abre el destino; se llama con la navegación ya montada.
  final void Function(DestinoAviso destino) alTocar;
  final Widget child;

  @override
  State<EscuchaToquesNotificacion> createState() =>
      _EscuchaToquesNotificacionState();
}

class _EscuchaToquesNotificacionState extends State<EscuchaToquesNotificacion> {
  StreamSubscription<String>? _suscripcion;

  @override
  void initState() {
    super.initState();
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
    final destino = DestinoAviso.deCarga(carga);
    if (destino == null || !mounted) return;
    widget.alTocar(destino);
  }

  @override
  void dispose() {
    unawaited(_suscripcion?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
