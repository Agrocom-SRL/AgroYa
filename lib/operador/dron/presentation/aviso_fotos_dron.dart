import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';
import 'package:agroya/operador/dron/presentation/fotos_dron_pantalla.dart';

/// «Falta subir fotos de tu dron», en el inicio del operador (ADR 0063): solo
/// un aviso, no bloquea nada. Lleva a las fotos del dron que no tiene o, si
/// son varios, a «Mis drones».
class AvisoFotosDron extends StatelessWidget {
  const AvisoFotosDron({required this.estado, this.alVolver, super.key});

  final EstadoCuenta estado;

  /// Corre al volver (para releer el estado de la cuenta).
  final VoidCallback? alVolver;

  Future<void> _abrir(BuildContext context) async {
    final sinFotos = estado.dronesSinFotos;
    final unico = sinFotos.length == 1 ? sinFotos.single.detalle : null;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => unico != null
            ? FotosDronPantalla(dron: unico)
            : const DronesPantalla(),
      ),
    );
    alVolver?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: const Key('aviso-fotos-dron'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GrupoFilasCampo(
          filas: [
            FilaAjusteCampo(
              clave: const Key('aviso-fotos-dron-subir'),
              icono: Icons.add_a_photo_outlined,
              titulo: l10n.cuentaAvisoFotosDronTitulo,
              detalle: l10n.cuentaAvisoFotosDronDetalle,
              alToque: () => _abrir(context),
            ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.xs),
      ],
    );
  }
}
