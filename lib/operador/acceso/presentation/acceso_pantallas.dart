import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/auth/cuenta/presentation/cuenta_en_eliminacion_pantalla.dart';
import 'package:agroya/nucleo/legal/presentation/compuerta_legal.dart';
import 'package:agroya/nucleo/auth/presentation/bloqueo_biometrico_widgets.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/acceso_cubit.dart';
import 'package:agroya/operador/acceso/presentation/entrada_celular_pantalla.dart';
import 'package:agroya/operador/acceso/presentation/portada_operador_pantalla.dart';
import 'package:agroya/operador/acceso/presentation/registro_proveedor_pantalla.dart';

/// La puerta de la app real del operador: mientras no hay
/// sesión pide el celular (ADR 0045); con sesión, [construir] arma la superficie.
class PuertaAcceso extends StatefulWidget {
  const PuertaAcceso({
    required this.construir,
    this.permiteRegistro = true,
    this.conPortada = false,
    this.nota,
    super.key,
  });

  final Widget Function(BuildContext, SesionProveedor) construir;

  /// El proveedor se registra solo y un administrador lo aprueba.
  final bool permiteRegistro;

  /// Host y versión al pie: un build apuntado al entorno equivocado se nota
  /// antes de operar (ADR 0004).
  final String? nota;

  /// Antes de la entrada muestra la portada del operador («Qué puedes hacer como
  /// operador»). Se ve una vez por arranque, mientras no hay sesión.
  final bool conPortada;

  @override
  State<PuertaAcceso> createState() => _PuertaAccesoState();
}

class _PuertaAccesoState extends State<PuertaAcceso> {
  late bool _verPortada = widget.conPortada;

  Widget Function(BuildContext, SesionProveedor) get construir =>
      widget.construir;
  bool get permiteRegistro => widget.permiteRegistro;
  String? get nota => widget.nota;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccesoCubit, AccesoEstado>(
      builder: (context, estado) => switch (estado) {
        AccesoVerificando() => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        AccesoSinSesion() when _verPortada => PortadaOperadorPantalla(
          alEntrar: () => setState(() => _verPortada = false),
          // El alta se abre sobre la entrada por celular: el cierre del
          // registro vuelve a la entrada, no a la portada.
          alRegistrarse: permiteRegistro
              ? () {
                  setState(() => _verPortada = false);
                  abrirRegistro(context);
                }
              : null,
        ),
        AccesoSinSesion() => EntradaCelularOperadorPantalla(
          estado: estado,
          permiteRegistro: permiteRegistro,
          alCerrar: () => setState(() => _verPortada = widget.conPortada),
        ),
        AccesoBloqueado(:final desbloqueando) => PantallaBloqueoBiometrico(
          desbloqueando: desbloqueando,
          alDesbloquear: context.read<AccesoCubit>().desbloquear,
          alEntrarConCelular: () =>
              context.read<AccesoCubit>().entrarConCelularTrasBloqueo(),
        ),
        AccesoEnEliminacion() => CuentaEnEliminacionPantalla(
          alConservada: context.read<AccesoCubit>().cuentaConservada,
          alCerrarSesion: context.read<AccesoCubit>().salir,
        ),
        AccesoDentro(:final sesion) => CompuertaLegal(
          alCerrarSesion: context.read<AccesoCubit>().salir,
          child: construir(context, sesion),
        ),
      },
    );
  }
}
