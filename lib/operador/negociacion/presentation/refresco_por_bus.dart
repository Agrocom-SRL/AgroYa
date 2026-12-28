import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

/// Refresca una lista del operador (Mis ofertas, Mis trabajos, solicitudes
/// abiertas) ante cualquier cambio del bus, si la cuenta cambió (aprobada, en
/// espera) y al volver a primer plano. Junta
/// avisos cercanos en una sola recarga ([antirrebote]) y se desuscribe al
/// cerrarse. [alRefrescar] debe ser en silencio: sin volver a la carga. Sin
/// bus en el árbol (demo y pruebas) no hace nada.
class RefrescoPorBus extends StatefulWidget {
  const RefrescoPorBus({
    required this.alRefrescar,
    required this.child,
    this.antirrebote = const Duration(milliseconds: 400),
    super.key,
  });

  final FutureOr<void> Function() alRefrescar;
  final Duration antirrebote;
  final Widget child;

  @override
  State<RefrescoPorBus> createState() => _RefrescoPorBusState();
}

class _RefrescoPorBusState extends State<RefrescoPorBus> {
  StreamSubscription<void>? _cambios;
  StreamSubscription<void>? _primerPlano;
  StreamSubscription<void>? _cuenta;
  Timer? _espera;

  @override
  void initState() {
    super.initState();
    final bus = context.read<BusDeCambios?>();
    _cambios = bus?.cambios.listen((_) => _programar());
    _cuenta = bus?.cuentaActualizada.listen((_) => _programar());
    _primerPlano = bus?.alVolverAPrimerPlano.listen((_) => _programar());
  }

  void _programar() {
    _espera?.cancel();
    _espera = Timer(widget.antirrebote, () {
      _espera = null;
      if (mounted) unawaited(Future.sync(widget.alRefrescar));
    });
  }

  @override
  void dispose() {
    _espera?.cancel();
    unawaited(_cambios?.cancel());
    unawaited(_primerPlano?.cancel());
    unawaited(_cuenta?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
