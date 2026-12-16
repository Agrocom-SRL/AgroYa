import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../ui/componentes/boton_primario_campo.dart';
import '../../../ui/componentes/pagina_perfil_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/cuenta_seguridad.dart';
import 'flujo_codigo_cubit.dart';
import 'flujo_codigo_vista.dart';

/// Abre «Verifica tu celular» sobre el teléfono de la cuenta. Devuelve `true`
/// si quedó verificado. Es opcional: la persona vuelve cuando quiera y la app
/// se lo ofrece en Mi cuenta mientras no lo verifique.
Future<bool> abrirVerificarCelularCuenta(BuildContext context) async {
  final repositorio = context.read<CuentaSeguridadRepositorio>();
  final verificado = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => RepositoryProvider<CuentaSeguridadRepositorio>.value(
        value: repositorio,
        child: const VerificarCelularCuentaPantalla(),
      ),
    ),
  );
  return verificado ?? false;
}

/// Página de la verificación del teléfono de una cuenta que ya existe: el
/// servidor envía un código por WhatsApp o SMS
/// (`POST /api/cuenta/telefono/verificacion`), la persona lo escribe y la app
/// lo confirma (`POST /api/cuenta/telefono/verificacion/confirmar`).
class VerificarCelularCuentaPantalla extends StatelessWidget {
  const VerificarCelularCuentaPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final repositorio = context.read<CuentaSeguridadRepositorio>();
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) => FlujoCodigoCubit(
        canales: CanalCodigo.paraTelefono,
        pedir: repositorio.pedirCodigoTelefono,
        confirmar: (codigo) async {
          await repositorio.confirmarTelefono(codigo);
          return null;
        },
      ),
      child: BlocBuilder<FlujoCodigoCubit, FlujoCodigoEstado>(
        builder: (context, estado) {
          final listo = estado.etapa == EtapaCodigo.listo;
          return PaginaPerfilCampo(
            titulo: l10n.verifWaCuentaTitulo,
            etiquetaVolver: l10n.componentesVolver,
            pie: listo
                ? BotonPrimarioCampo(
                    key: const Key('verificacion-listo'),
                    texto: l10n.verifWaCuentaListo,
                    anchoCompleto: true,
                    onPressed: () => Navigator.of(context).pop(true),
                  )
                : null,
            cuerpo: ListView(
              padding: PaginaPerfilCampo.relleno,
              children: [
                if (listo)
                  const _Verificado()
                else
                  FlujoCodigoVista(
                    tituloElegir: l10n.cuentaVerificaTelefono,
                    detalleElegir: l10n.cuentaVerificarDetalle,
                    textoConfirmar: l10n.cuentaVerificar,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Verificado extends StatelessWidget {
  const _Verificado();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Icon(
            Icons.verified_outlined,
            size: 48,
            color: context.paleta.exito,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            l10n.cuentaTelefonoQuedoVerificado,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
