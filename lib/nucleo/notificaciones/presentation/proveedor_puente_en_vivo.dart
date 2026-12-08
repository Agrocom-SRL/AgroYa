import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/notificaciones/domain/puente_en_vivo.dart';

/// Provee el [PuenteEnVivo] de la sesión por encima del `Navigator`, para que
/// las pantallas que se apilan (chat, ofertas, negociación) lo encuentren y se
/// registren con `MarcaPantallaAbierta`. Lo que se provee dentro del shell
/// queda debajo del `Navigator` y las rutas apiladas no lo ven.
class ProveedorPuenteEnVivo extends StatefulWidget {
  const ProveedorPuenteEnVivo({required this.child, super.key});

  final Widget child;

  @override
  State<ProveedorPuenteEnVivo> createState() => _ProveedorPuenteEnVivoState();
}

class _ProveedorPuenteEnVivoState extends State<ProveedorPuenteEnVivo> {
  final _puente = PuenteEnVivo();

  @override
  void dispose() {
    _puente.cerrar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepositoryProvider<PuenteEnVivo>.value(
    value: _puente,
    child: widget.child,
  );
}
