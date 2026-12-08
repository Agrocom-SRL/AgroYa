import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

/// Corre [alRevisar] al montarse y cada [periodo] solo mientras la app está
/// al frente (`AppLifecycleState.resumed`): al pasar a segundo plano detiene
/// el temporizador, al volver revisa enseguida y retoma el ritmo, y al
/// desmontarse (cerrar sesión) se detiene. No hay push ni servicio en segundo
/// plano: es online-first y lo que no se puede revisar sin red se reintenta
/// en la próxima vuelta (quien revisa no lanza ni encola nada). Al volver a
/// primer plano además lo publica en el [BusDeCambios] (si hay uno en el
/// árbol) para que las pantallas abiertas recarguen.
class RevisorEnPrimerPlano extends StatefulWidget {
  const RevisorEnPrimerPlano({
    required this.alRevisar,
    required this.child,
    this.periodo = const Duration(seconds: 30),
    super.key,
  });

  final Future<void> Function() alRevisar;
  final Duration periodo;
  final Widget child;

  @override
  State<RevisorEnPrimerPlano> createState() => _RevisorEnPrimerPlanoState();
}

class _RevisorEnPrimerPlanoState extends State<RevisorEnPrimerPlano>
    with WidgetsBindingObserver {
  Timer? _temporizador;
  BusDeCambios? _bus;

  @override
  void initState() {
    super.initState();
    _bus = context.read<BusDeCambios?>();
    WidgetsBinding.instance.addObserver(this);
    final estado = WidgetsBinding.instance.lifecycleState;
    if (estado == null || estado == AppLifecycleState.resumed) _iniciar();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) {
      _bus?.publicarPrimerPlano();
      _iniciar();
    } else {
      _detener();
    }
  }

  void _iniciar() {
    _temporizador?.cancel();
    unawaited(_revisar());
    _temporizador = Timer.periodic(
      widget.periodo,
      (_) => unawaited(_revisar()),
    );
  }

  Future<void> _revisar() async {
    try {
      await widget.alRevisar();
    } on Object {
      // Una revisión que falla no debe tumbar la app: la próxima reintenta.
    }
  }

  void _detener() {
    _temporizador?.cancel();
    _temporizador = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
