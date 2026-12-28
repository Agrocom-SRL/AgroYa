import 'package:flutter/material.dart';

import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/aviso_estado_cuenta.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// En lugar de la lista de solicitudes nuevas: la cuenta está en espera. Dice
/// el motivo y lo que falta, y lleva al Estado de cuenta. La regla es del
/// servidor (`permisos.recibe_solicitudes` o `403 cuenta_en_espera`).
class MercadoEnEspera extends StatelessWidget {
  const MercadoEnEspera({required this.estado, this.alVolver, super.key});

  final EstadoCuenta estado;
  final VoidCallback? alVolver;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.paleta.fondo,
      child: SafeArea(
        child: ListView(
          key: const Key('mercado-en-espera'),
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          children: [
            AvisoEstadoCuenta(
              estado: estado,
              paraOperador: true,
              alVolver: alVolver,
            ),
          ],
        ),
      ),
    );
  }
}
