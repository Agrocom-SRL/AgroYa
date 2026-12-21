import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/boton_principal_marketplace.dart';
import '../../../nucleo/ui/componentes/boton_primario_campo.dart';
import '../../../nucleo/ui/componentes/boton_secundario_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/auth/presentation/lienzo_acceso.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart'
    show RolApp;

/// Aviso al abrir la app con un registro a medias guardado en el teléfono
/// (ADR 0045, nota 2026-12-15): «¿Deseas continuar con el registro de
/// {nombre}?». Una acción principal («Continuar», a la verificación del
/// celular guardado), una secundaria («Editar», a nombre y apellido) y un
/// botón de texto («No soy yo», borra lo guardado y abre la entrada).
class RetomarRegistroPantalla extends StatelessWidget {
  const RetomarRegistroPantalla({
    required this.nombre,
    required this.alContinuar,
    required this.alEditar,
    required this.alNoSoyYo,
    super.key,
  });

  /// «Nombre Apellido» guardado.
  final String nombre;

  final VoidCallback alContinuar;
  final VoidCallback alEditar;
  final VoidCallback alNoSoyYo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    return LienzoAcceso(
      rol: RolApp.cliente,
      child: Padding(
        padding: const EdgeInsets.all(EspaciadoCampo.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.registroRetomarTitulo(nombre),
                key: const Key('retomar-registro-titulo'),
                style: texto.headlineSmall,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              l10n.registroRetomarApoyo,
              style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
            ),
            const SizedBox(height: EspaciadoCampo.xl),
            BotonPrimarioCampo(
              key: const Key('retomar-registro-continuar'),
              texto: l10n.registroRetomarContinuar,
              onPressed: alContinuar,
              anchoCompleto: true,
            ),
            const SizedBox(height: EspaciadoCampo.m),
            BotonSecundarioCampo(
              key: const Key('retomar-registro-editar'),
              texto: l10n.registroRetomarEditar,
              onPressed: alEditar,
              anchoCompleto: true,
            ),
            const SizedBox(height: EspaciadoCampo.s),
            TextButton(
              key: const Key('retomar-registro-no-soy-yo'),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(
                  BotonPrincipalMarketplace.altoMinimo,
                ),
              ),
              onPressed: alNoSoyYo,
              child: Text(l10n.registroRetomarNoSoyYo),
            ),
          ],
        ),
      ),
    );
  }
}
