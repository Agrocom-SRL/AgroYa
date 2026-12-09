import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

/// Qué pantalla de una solicitud se registra en el [BusDeCambios].
enum PantallaDeSolicitud { chat, negociacion, trabajo }

/// Registra que esta pantalla está abierta para una solicitud: el revisor en
/// primer plano no suena por un mensaje del chat que ya se está leyendo, y en
/// vez de avisar de un cambio en la negociación que se está viendo, pide
/// [alRefrescar]. Sin puente en el árbol (demo y pruebas) no hace nada.
class MarcaPantallaAbierta extends StatefulWidget {
  const MarcaPantallaAbierta({
    required this.solicitudId,
    required this.pantalla,
    required this.child,
    this.alRefrescar,
    super.key,
  });

  final int solicitudId;
  final PantallaDeSolicitud pantalla;

  /// Vuelve a leer la pantalla; recibe el contexto de este widget.
  final void Function(BuildContext context)? alRefrescar;
  final Widget child;

  @override
  State<MarcaPantallaAbierta> createState() => _MarcaPantallaAbiertaState();
}

class _MarcaPantallaAbiertaState extends State<MarcaPantallaAbierta> {
  BusDeCambios? _puente;
  StreamSubscription<CambioDeSolicitud>? _refrescos;

  ValueNotifier<int?>? get _campo => switch (widget.pantalla) {
    PantallaDeSolicitud.chat => _puente?.chatAbierto,
    PantallaDeSolicitud.negociacion => _puente?.negociacionAbierta,
    PantallaDeSolicitud.trabajo => null,
  };

  @override
  void initState() {
    super.initState();
    _puente = context.read<BusDeCambios?>();
    _campo?.value = widget.solicitudId;
    if (widget.pantalla == PantallaDeSolicitud.trabajo) {
      _puente?.abrirTrabajo(widget.solicitudId);
    }
    _refrescos = _puente?.cambiosDe(widget.solicitudId).listen((c) {
      if (widget.pantalla == PantallaDeSolicitud.trabajo) return;
      final esChat = widget.pantalla == PantallaDeSolicitud.chat;
      if (c.esMensaje == esChat && mounted) {
        widget.alRefrescar?.call(context);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_refrescos?.cancel());
    if (widget.pantalla == PantallaDeSolicitud.trabajo) {
      _puente?.cerrarTrabajo(widget.solicitudId);
    }
    final campo = _campo;
    if (campo != null && campo.value == widget.solicitudId) campo.value = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
