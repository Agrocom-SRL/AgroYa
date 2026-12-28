import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

/// Relee una pantalla que muestra datos de la cuenta (Perfil, Mis datos, Mis
/// drones) cuando la cuenta pudo cambiar o la app vuelve a primer plano.
/// Junta avisos cercanos en una sola lectura ([antirrebote]). [alRefrescar]
/// debe ser en silencio: sin volver a la carga. Sin bus en el árbol (demo y
/// pruebas) no hace nada.
class RefrescoPorCuenta extends StatefulWidget {
  const RefrescoPorCuenta({
    required this.alRefrescar,
    required this.child,
    this.antirrebote = const Duration(milliseconds: 400),
    super.key,
  });

  final FutureOr<void> Function() alRefrescar;
  final Duration antirrebote;
  final Widget child;

  @override
  State<RefrescoPorCuenta> createState() => _RefrescoPorCuentaState();
}

class _RefrescoPorCuentaState extends State<RefrescoPorCuenta> {
  StreamSubscription<void>? _cuenta;
  StreamSubscription<void>? _primerPlano;
  Timer? _espera;

  @override
  void initState() {
    super.initState();
    final bus = context.read<BusDeCambios?>();
    _cuenta = bus?.cuentaActualizada.listen((_) => _programar());
    _primerPlano = bus?.alVolverAPrimerPlano.listen((_) => _programar());
  }

  void _programar() {
    _espera ??= Timer(widget.antirrebote, () {
      _espera = null;
      if (mounted) unawaited(Future.sync(widget.alRefrescar));
    });
  }

  @override
  void dispose() {
    _espera?.cancel();
    unawaited(_cuenta?.cancel());
    unawaited(_primerPlano?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
