import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

/// Provee el [BusDeCambios] de la sesión por encima del `Navigator`, para que
/// las pantallas que se apilan (chat, ofertas, negociación) lo encuentren y se
/// registren con `MarcaPantallaAbierta`. Lo que se provee dentro del shell
/// queda debajo del `Navigator` y las rutas apiladas no lo ven.
class ProveedorBusDeCambios extends StatefulWidget {
  const ProveedorBusDeCambios({
    required this.child,
    this.crearPuente,
    super.key,
  });

  /// Arma el puente del socket con el bus de la sesión. Sin él (demo,
  /// pruebas) no hay canal en vivo y la app sigue con su consulta.
  final PuenteSocket Function(BusDeCambios bus)? crearPuente;

  final Widget child;

  @override
  State<ProveedorBusDeCambios> createState() => _ProveedorBusDeCambiosState();
}

class _ProveedorBusDeCambiosState extends State<ProveedorBusDeCambios> {
  final _puente = BusDeCambios();
  late final PuenteSocket? _socket = widget.crearPuente?.call(_puente);

  @override
  void dispose() {
    unawaited(_socket?.detener());
    _puente.cerrar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final socket = _socket;
    return RepositoryProvider<BusDeCambios>.value(
      value: _puente,
      child: socket == null
          ? widget.child
          : RepositoryProvider<PuenteSocket>.value(
              value: socket,
              child: widget.child,
            ),
    );
  }
}
