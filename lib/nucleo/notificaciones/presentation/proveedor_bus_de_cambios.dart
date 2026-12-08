import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

/// Provee el [BusDeCambios] de la sesión por encima del `Navigator`, para que
/// las pantallas que se apilan (chat, ofertas, negociación) lo encuentren y se
/// registren con `MarcaPantallaAbierta`. Lo que se provee dentro del shell
/// queda debajo del `Navigator` y las rutas apiladas no lo ven.
class ProveedorBusDeCambios extends StatefulWidget {
  const ProveedorBusDeCambios({required this.child, super.key});

  final Widget child;

  @override
  State<ProveedorBusDeCambios> createState() => _ProveedorBusDeCambiosState();
}

class _ProveedorBusDeCambiosState extends State<ProveedorBusDeCambios> {
  final _puente = BusDeCambios();

  @override
  void dispose() {
    _puente.cerrar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepositoryProvider<BusDeCambios>.value(
    value: _puente,
    child: widget.child,
  );
}
