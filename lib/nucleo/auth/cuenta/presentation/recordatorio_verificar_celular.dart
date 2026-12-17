import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../domain/cuenta_seguridad.dart';
import 'recuperar_cuenta_pantalla.dart';

/// Un recordatorio único tras iniciar sesión (ADR 0071): si el celular de la
/// cuenta aún no está verificado, un aviso breve con «Verificar». No bloquea
/// nada ni vuelve a aparecer mientras dure esta sesión; en Mi cuenta queda la
/// fila para hacerlo cuando la persona quiera. «Verificar» abre el paso del
/// celular de «Recuperar tu cuenta» (SMS de Firebase, ADR 0050). Si la app no tiene el
/// repositorio de seguridad (pruebas y demos mínimas) o no hay red, no hace
/// nada.
class RecordatorioVerificarCelular extends StatefulWidget {
  const RecordatorioVerificarCelular({required this.child, super.key});

  final Widget child;

  @override
  State<RecordatorioVerificarCelular> createState() =>
      _RecordatorioVerificarCelularState();
}

class _RecordatorioVerificarCelularState
    extends State<RecordatorioVerificarCelular> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revisar());
  }

  Future<void> _revisar() async {
    final CuentaSeguridadRepositorio repositorio;
    try {
      repositorio = context.read<CuentaSeguridadRepositorio>();
    } on ProviderNotFoundException {
      return;
    }
    final PerfilSeguridad perfil;
    try {
      perfil = await repositorio.perfil();
    } on CuentaFalla {
      return;
    }
    if (!mounted || perfil.telefonoVerificado) return;
    final l10n = AppLocalizations.of(context);
    final mensajero = ScaffoldMessenger.maybeOf(context);
    final contexto = context;
    mensajero?.showSnackBar(
      SnackBar(
        key: const Key('recordatorio-verificar-celular'),
        duration: const Duration(seconds: 10),
        content: Text(l10n.verifWaRecordatorio),
        action: SnackBarAction(
          label: l10n.verifWaAvisoAccion,
          onPressed: () {
            if (!contexto.mounted) return;
            abrirVerificarContacto(
              contexto,
              canal: CanalCodigo.sms,
              actual: perfil.telefono,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
