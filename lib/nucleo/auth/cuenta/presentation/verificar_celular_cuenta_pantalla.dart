import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../ui/componentes/boton_primario_campo.dart';
import '../../../ui/componentes/pagina_perfil_campo.dart';
import '../domain/cuenta_seguridad.dart';
import 'verificacion_whatsapp_cubit.dart';
import 'verificacion_whatsapp_vista.dart';
import 'verificar_telefono_hoja.dart';

/// Abre «Verifica tu celular» sobre el teléfono de la cuenta (ADR 0071).
/// Devuelve `true` si quedó verificado. Es opcional: la persona vuelve
/// cuando quiera y la app se lo ofrece en Mi cuenta mientras no lo verifique.
Future<bool> abrirVerificarCelularCuenta(
  BuildContext context, {
  AbridorDeWhatsapp abridor = abrirEnAplicacionExterna,
}) async {
  final repositorio = context.read<CuentaSeguridadRepositorio>();
  final verificado = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => RepositoryProvider<CuentaSeguridadRepositorio>.value(
        value: repositorio,
        child: VerificarCelularCuentaPantalla(abridor: abridor),
      ),
    ),
  );
  return verificado ?? false;
}

/// Página de la verificación del teléfono de una cuenta que ya existe. Es el
/// mismo flujo del registro, con sesión y sin token: al llegar el mensaje, el
/// servidor marca el teléfono como verificado.
class VerificarCelularCuentaPantalla extends StatelessWidget {
  const VerificarCelularCuentaPantalla({
    this.abridor = abrirEnAplicacionExterna,
    super.key,
  });

  final AbridorDeWhatsapp abridor;

  @override
  Widget build(BuildContext context) {
    final repositorio = context.read<CuentaSeguridadRepositorio>();
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) => VerificacionWhatsappCubit(
        iniciar: repositorio.iniciarVerificacionCuenta,
        consultar: repositorio.consultarVerificacionCuenta,
      )..iniciar(),
      child: BlocBuilder<VerificacionWhatsappCubit, VerificacionWhatsappEstado>(
        builder: (context, estado) => PaginaPerfilCampo(
          titulo: l10n.verifWaCuentaTitulo,
          etiquetaVolver: l10n.componentesVolver,
          pie: estado.etapa == EtapaVerificacionWhatsapp.verificada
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
              VerificacionWhatsappVista(
                apoyo: l10n.verifWaCuentaApoyo,
                abridor: abridor,
                alOfrecerSms: () async {
                  final ok = await mostrarVerificarTelefono(context);
                  if (ok && context.mounted) Navigator.of(context).pop(true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
