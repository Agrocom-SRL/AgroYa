import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/boton_primario_campo.dart';
import '../../ui/componentes/encabezado_de_marca.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';

/// «Actualiza AgroYa»: pantalla completa que bloquea una versión de la app
/// más vieja que la mínima. Sin atrás ni cierre; la única acción abre la
/// tienda.
class ActualizaPantalla extends StatelessWidget {
  const ActualizaPantalla({
    required this.rol,
    required this.alActualizar,
    super.key,
  });

  final RolApp rol;
  final VoidCallback alActualizar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: paleta.fondo,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EncabezadoDeMarca(rol: rol),
                const Spacer(),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.versionActualizaTitulo,
                    style: texto.headlineMedium?.copyWith(color: paleta.texto),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.m),
                Text(
                  l10n.versionActualizaTexto,
                  style: texto.bodyLarge?.copyWith(color: paleta.texto),
                ),
                const Spacer(),
                BotonPrimarioCampo(
                  key: const Key('version-actualizar'),
                  texto: l10n.versionActualizaAccion,
                  onPressed: alActualizar,
                  anchoCompleto: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
