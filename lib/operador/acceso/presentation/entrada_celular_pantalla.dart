import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/verificacion_celular_registro.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/acceso/presentation/acceso_cubit.dart';
import 'package:agroya/operador/acceso/presentation/registro_proveedor_pantalla.dart';

/// La entrada del operador (ADR 0045, etapas 2 y 3): primero el celular,
/// luego el código de WhatsApp, y con el token la sesión
/// (`POST /api/sesion/por-celular`). Sin usuario ni contraseña. Si el número
/// no tiene cuenta, sigue al registro con el mismo token; si la entrada
/// falla, vuelve a pedir el número con el aviso de por qué.
class EntradaCelularOperadorPantalla extends StatefulWidget {
  const EntradaCelularOperadorPantalla({
    required this.estado,
    required this.alCerrar,
    this.permiteRegistro = true,
    super.key,
  });

  final AccesoSinSesion estado;

  /// La ✕ de la verificación: vuelve a la portada.
  final VoidCallback alCerrar;

  /// «Crear cuenta» abre el registro por celular del operador.
  final bool permiteRegistro;

  @override
  State<EntradaCelularOperadorPantalla> createState() =>
      _EntradaCelularOperadorPantallaState();
}

class _EntradaCelularOperadorPantallaState
    extends State<EntradaCelularOperadorPantalla> {
  /// Cambia tras cada intento: la verificación vuelve a pedir el número.
  int _intento = 0;

  Future<void> _entrar(String telefono, String token) async {
    final acceso = context.read<AccesoCubit>();
    final sinCuenta = await acceso.entrarConCelular(token);
    if (!mounted) return;
    setState(() => _intento++);
    if (sinCuenta && widget.permiteRegistro) {
      await abrirRegistro(context, telefono: telefono, token: token);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final e = widget.estado;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: e.enviando
                ? const Center(
                    child: CircularProgressIndicator(
                      key: Key('entrada-enviando'),
                    ),
                  )
                : VerificacionCelularRegistro(
                    key: ValueKey('entrada-celular-$_intento'),
                    rol: RolApp.operador,
                    aviso: e.mensaje,
                    alCerrar: widget.alCerrar,
                    alVerificado: _entrar,
                  ),
          ),
          if (widget.permiteRegistro && !e.enviando)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
                child: TextButton(
                  key: const Key('entrada-crear-cuenta'),
                  onPressed: () => abrirRegistro(context),
                  child: Text(l10n.proveedorAccesoCrearCuenta),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
