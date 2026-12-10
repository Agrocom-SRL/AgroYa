import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/cuenta_en_eliminacion_pantalla.dart';
import 'package:agroya/nucleo/legal/presentation/compuerta_legal.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import 'package:agroya/nucleo/auth/presentation/bloqueo_biometrico_widgets.dart';
import 'package:agroya/nucleo/auth/presentation/pagina_ingreso.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/acceso_cubit.dart';
import 'package:agroya/operador/acceso/presentation/portada_operador_pantalla.dart';
import 'package:agroya/operador/acceso/presentation/registro_proveedor_pantalla.dart';

/// La puerta de la app real del operador: mientras no hay
/// sesión muestra el ingreso; con sesión, [construir] arma la superficie.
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

  /// Antes del ingreso muestra la portada del operador («Qué puedes hacer como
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
          // El alta se abre sobre el ingreso: «Ya tienes una cuenta» y el
          // cierre del registro vuelven al ingreso, no a la portada.
          alRegistrarse: permiteRegistro
              ? () {
                  setState(() => _verPortada = false);
                  abrirRegistro(context);
                }
              : null,
        ),
        AccesoSinSesion() => IngresoProveedorPantalla(
          estado: estado,
          permiteRegistro: permiteRegistro,
          nota: nota,
        ),
        AccesoBloqueado(:final desbloqueando) => PantallaBloqueoBiometrico(
          desbloqueando: desbloqueando,
          alDesbloquear: context.read<AccesoCubit>().desbloquear,
          alUsarContrasena: () => context.read<AccesoCubit>().usarContrasena(),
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

/// Ingreso del operador con el lenguaje del ingreso del cliente: la marca con
/// el distintivo «Operador», el título, usuario y contraseña en campos del
/// catálogo y una sola acción principal. Requiere red: si falla, el aviso
/// dice por qué (sin señal va como alerta con su ícono) y lo escrito se
/// conserva. Debajo, «Olvidé mi contraseña» y el alta del operador.
class IngresoProveedorPantalla extends StatefulWidget {
  const IngresoProveedorPantalla({
    required this.estado,
    this.permiteRegistro = true,
    this.nota,
    super.key,
  });

  final AccesoSinSesion estado;
  final bool permiteRegistro;
  final String? nota;

  @override
  State<IngresoProveedorPantalla> createState() =>
      _IngresoProveedorPantallaState();
}

class _IngresoProveedorPantallaState extends State<IngresoProveedorPantalla> {
  final _clave = GlobalKey<FormState>();
  final _usuario = TextEditingController();
  final _contrasena = TextEditingController();
  bool _intentado = false;

  @override
  void dispose() {
    _usuario.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  /// «Olvidé mi contraseña»: al terminar deja el usuario en el campo.
  Future<void> _recuperarAcceso() async {
    final usuario = await abrirRecuperarAcceso(
      context,
      app: AppCuenta.proveedor,
      identificador: _usuario.text,
    );
    if (usuario != null && usuario.isNotEmpty && mounted) {
      _usuario.text = usuario;
      _contrasena.clear();
    }
  }

  void _entrar() {
    setState(() => _intentado = true);
    if (!(_clave.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    context.read<AccesoCubit>().ingresar(_usuario.text, _contrasena.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final e = widget.estado;
    final mensaje = e.mensaje;
    return PaginaIngreso(
      rol: RolApp.operador,
      claves: const ClavesIngreso(
        usuario: Key('ingreso-usuario'),
        contrasena: Key('ingreso-contrasena'),
        ingresar: Key('ingreso-entrar'),
        recuperar: Key('ingreso-recuperar'),
        registro: Key('ingreso-registro'),
      ),
      formulario: _clave,
      autovalidar: _intentado,
      usuario: _usuario,
      contrasena: _contrasena,
      titulo: l10n.proveedorAccesoEntraCuenta,
      subtitulo: l10n.proveedorAccesoConUsuarioContrasena,
      etiquetaUsuario: l10n.accesoUsuarioOCelular,
      etiquetaContrasena: l10n.proveedorAccesoContrasena,
      validarUsuario: (v) =>
          (v ?? '').trim().isEmpty ? l10n.proveedorAccesoEscribeUsuario : null,
      validarContrasena: (v) =>
          (v ?? '').isEmpty ? l10n.proveedorAccesoEscribeContrasena : null,
      textoIngresar: l10n.proveedorAccesoEntrar,
      textoRegistro: l10n.proveedorAccesoRegistrate,
      enviando: e.enviando,
      enEspera: e.enEspera,
      alIngresar: _entrar,
      alRecuperar: _recuperarAcceso,
      alRegistrar: widget.permiteRegistro ? () => abrirRegistro(context) : null,
      mensaje: mensaje,
      tonoMensaje: e.sinConexion || e.sesionVencida
          ? TonoAviso.alerta
          : TonoAviso.error,
      iconoMensaje: e.sinConexion ? Icons.wifi_off_rounded : null,
    );
  }
}
