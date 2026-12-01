import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../ui/componentes/pagina_perfil_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/cuenta_seguridad.dart';
import 'flujo_codigo_cubit.dart';
import 'flujo_codigo_vista.dart';

/// Cambiar la contraseña con la sesión abierta: el código llega por el medio
/// que la persona elige y prueba que la cuenta es suya (no se pide la
/// contraseña actual). Los demás dispositivos quedan sin sesión. Usa la
/// plantilla de las páginas del perfil ([PaginaPerfilCampo]).
class CambiarContrasenaPantalla extends StatelessWidget {
  const CambiarContrasenaPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final repositorio = context.read<CuentaSeguridadRepositorio>();
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) => FlujoCodigoCubit(
        pedir: (canal) => repositorio.pedirCodigoContrasena(canal),
        confirmar: (codigo, contrasena) async {
          await repositorio.cambiarContrasena(
            codigo: codigo,
            contrasenaNueva: contrasena ?? '',
          );
          return null;
        },
      ),
      child: PaginaPerfilCampo(
        titulo: l10n.cuentaCambiarContrasena,
        etiquetaVolver: l10n.componentesVolver,
        cuerpo: BlocBuilder<FlujoCodigoCubit, FlujoCodigoEstado>(
          builder: (context, estado) => ListView(
            padding: PaginaPerfilCampo.relleno,
            children: [
              if (estado.etapa == EtapaCodigo.listo)
                const _Exito()
              else
                FlujoCodigoVista(
                  tituloElegir: l10n.cuentaCambiarConfirmaTitulo,
                  detalleElegir: l10n.cuentaCambiarConfirmaDetalle,
                  textoConfirmar: l10n.cuentaCambiarContrasena,
                  pideContrasenaNueva: true,
                  estiloCampo: EstiloCampo.limpio,
                  tonoConfirmar: PaginaPerfilCampo.tonoPrincipal(context),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Exito extends StatelessWidget {
  const _Exito();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: EspaciadoCampo.xl),
        EstadoFinalPaginaCampo(
          icono: Icons.check_rounded,
          titulo: l10n.cuentaCambiarExitoTitulo,
          detalle: l10n.cuentaCambiarExitoDetalle,
        ),
        const SizedBox(height: EspaciadoCampo.xl),
        BotonPrincipalMarketplace(
          key: const Key('contrasena-listo'),
          texto: l10n.cuentaListo,
          alto: ObjetivoTactilCampo.guantes,
          tono: PaginaPerfilCampo.tonoPrincipal(context),
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
