import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../presentation/pagina_acceso.dart';
import '../../../ui/componentes/encabezado_de_marca.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/cuenta_seguridad.dart';

/// `409 cuenta_ya_registrada`: el teléfono o el documento ya tienen cuenta.
/// No crea nada ni dice cuál de los dos datos chocó; explica y ofrece entrar.
/// Un proveedor con el registro a medias, al iniciar
/// sesión, continúa donde quedó (`siguiente_paso`), sin crear otra cuenta.
class CuentaYaRegistradaPantalla extends StatelessWidget {
  const CuentaYaRegistradaPantalla({
    required this.app,
    required this.alIniciarSesion,
    this.tipoCuenta,
    super.key,
  });

  final AppCuenta app;

  /// `tipo_cuenta` del cuerpo del `409`, si vino.
  final String? tipoCuenta;
  final VoidCallback alIniciarSesion;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final l10n = AppLocalizations.of(context);
    final deOtraApp = tipoCuenta != null && tipoCuenta != app.codigo;
    return PaginaAcceso(
      rol: switch (app) {
        AppCuenta.cliente => RolApp.cliente,
        AppCuenta.proveedor => RolApp.operador,
      },
      conVolver: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ExcludeSemantics(
              child: Icon(
                Icons.person_search_outlined,
                size: 56,
                color: paleta.acentoTexto,
              ),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          Semantics(
            header: true,
            child: Text(
              l10n.cuentaYaRegistradaTitulo,
              style: texto.headlineSmall,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          Text(
            deOtraApp
                ? (tipoCuenta == 'proveedor'
                      ? l10n.cuentaYaRegistradaComoOperador
                      : l10n.cuentaYaRegistradaComoCliente)
                : l10n.cuentaYaRegistradaDetalle,
            style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
            textAlign: TextAlign.center,
          ),
          if (app == AppCuenta.proveedor && !deOtraApp) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Text(
              l10n.cuentaYaRegistradaRegistroIncompleto,
              style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: EspaciadoCampo.xl),
          if (!deOtraApp)
            BotonPrincipalMarketplace(
              key: const Key('ya-registrada-iniciar-sesion'),
              texto: l10n.cuentaIniciarSesion,
              alto: ObjetivoTactilCampo.guantes,
              onPressed: alIniciarSesion,
            )
          else
            BotonPrincipalMarketplace(
              key: const Key('ya-registrada-volver'),
              texto: l10n.cuentaVolver,
              alto: ObjetivoTactilCampo.guantes,
              onPressed: alIniciarSesion,
            ),
        ],
      ),
    );
  }
}
