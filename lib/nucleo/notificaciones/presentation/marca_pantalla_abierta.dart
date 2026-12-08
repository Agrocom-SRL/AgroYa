import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/notificaciones/domain/puente_en_vivo.dart';

/// Qué pantalla de una solicitud se registra en el [PuenteEnVivo].
enum PantallaDeSolicitud { chat, negociacion }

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
  PuenteEnVivo? _puente;
  StreamSubscription<int>? _refrescos;

  ValueNotifier<int?>? get _campo => switch (widget.pantalla) {
    PantallaDeSolicitud.chat => _puente?.chatAbierto,
    PantallaDeSolicitud.negociacion => _puente?.negociacionAbierta,
  };

  @override
  void initState() {
    super.initState();
    _puente = context.read<PuenteEnVivo?>();
    _campo?.value = widget.solicitudId;
    _refrescos = _puente?.refrescos.listen((id) {
      if (id == widget.solicitudId && mounted) {
        widget.alRefrescar?.call(context);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_refrescos?.cancel());
    final campo = _campo;
    if (campo != null && campo.value == widget.solicitudId) campo.value = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
