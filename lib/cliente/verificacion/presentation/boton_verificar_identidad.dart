import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/verificacion/domain/verificacion_repositorio.dart';
import 'package:agroya/nucleo/verificacion/presentation/verificacion_pantalla.dart';

/// «Verificar mi identidad»: la salida de los avisos de cuenta sin aprobar
/// (`cuenta_no_aprobada`) y de una verificación rechazada hacia la pantalla
/// de verificación. Si la app no compuso el repositorio, no se muestra.
class BotonVerificarIdentidad extends StatelessWidget {
  const BotonVerificarIdentidad({super.key, this.alVolver});

  /// Corre al volver de la verificación (para releer la cuenta).
  final VoidCallback? alVolver;

  /// `true` si el árbol tiene el repositorio de verificación.
  static bool disponible(BuildContext context) =>
      context.read<VerificacionRepositorio?>() != null;

  @override
  Widget build(BuildContext context) {
    if (!disponible(context)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        key: const Key('verificar-identidad'),
        onPressed: () => abrirVerificacion(context, alVolver: alVolver),
        style: TextButton.styleFrom(
          foregroundColor: context.paleta.acentoTexto,
          minimumSize: const Size(
            ObjetivoTactilCampo.minimo,
            ObjetivoTactilCampo.minimo,
          ),
          textStyle: TipografiaCampo.etiquetaCampo,
        ),
        child: Text(l10n.verificacionBoton),
      ),
    );
  }
}
