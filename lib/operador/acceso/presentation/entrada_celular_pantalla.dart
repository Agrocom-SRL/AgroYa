import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/puerta_acceso.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/entrada_celular_cubit.dart';
import 'package:agroya/operador/acceso/presentation/verificacion_celular_paso.dart';

/// La entrada del operador (ADR 0045, etapas 2 y 3): primero el celular,
/// luego el código de verificación, y con el token la sesión
/// (`POST /api/sesion/por-celular`). Sin usuario ni contraseña. Si el número
/// no tiene cuenta, sigue al registro con el mismo token; si la entrada
/// falla, vuelve a pedir el número con el aviso de por qué. La muestra la
/// puerta común ([PuertaAcceso]) mientras no hay sesión.
class EntradaCelularOperadorPantalla extends StatelessWidget {
  const EntradaCelularOperadorPantalla({
    required this.control,
    this.permiteRegistro = true,
    super.key,
  });

  final ControlAcceso<SesionProveedor> control;

  /// «Crear cuenta» abre el registro por celular del operador.
  final bool permiteRegistro;

  @override
  Widget build(BuildContext context) {
    // Fuera de `create`: el proveedor no admite depender de un
    // `InheritedWidget` mientras crea su valor.
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => EntradaCelularCubit(
        context.read<AccesoOperador>(),
        l10n,
        alEntrar: control.alEntrar,
        sesionVencida: control.sesionVencida,
      ),
      child: BlocBuilder<EntradaCelularCubit, EntradaEstado>(
        builder: (context, estado) => _Entrada(
          estado: estado,
          control: control,
          permiteRegistro: permiteRegistro,
        ),
      ),
    );
  }
}

class _Entrada extends StatefulWidget {
  const _Entrada({
    required this.estado,
    required this.control,
    required this.permiteRegistro,
  });

  final EntradaEstado estado;
  final ControlAcceso<SesionProveedor> control;
  final bool permiteRegistro;

  @override
  State<_Entrada> createState() => _EntradaState();
}

class _EntradaState extends State<_Entrada> {
  /// Cambia tras cada intento: la verificación vuelve a pedir el número.
  int _intento = 0;

  Future<void> _entrar(String telefono, String token) async {
    final entrada = context.read<EntradaCelularCubit>();
    final sinCuenta = await entrada.entrarConCelular(token);
    if (!mounted) return;
    setState(() => _intento++);
    if (sinCuenta && widget.permiteRegistro) {
      widget.control.alCrearCuenta(telefono: telefono, token: token);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final e = widget.estado;
    if (e.enviando) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(key: Key('entrada-enviando')),
        ),
      );
    }
    return VerificacionCelularPaso(
      key: ValueKey('entrada-celular-$_intento'),
      rol: RolApp.operador,
      titulo: l10n.entradaCelularTitulo,
      apoyo: l10n.entradaCelularApoyo,
      aviso: e.mensaje,
      alVolver: widget.control.alVolver,
      alVerificado: _entrar,
      despuesDelBoton: widget.permiteRegistro
          ? TextButton(
              key: const Key('entrada-crear-cuenta'),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(
                  BotonPrincipalMarketplace.altoMinimo,
                ),
              ),
              onPressed: () => widget.control.alCrearCuenta(),
              child: Text(l10n.entradaCelularCrearCuenta),
            )
          : null,
    );
  }
}
