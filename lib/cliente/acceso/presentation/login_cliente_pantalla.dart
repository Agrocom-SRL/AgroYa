import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import '../../../nucleo/auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import '../../../nucleo/marketplace/ui/aviso_marketplace.dart';
import '../../../nucleo/auth/presentation/pagina_ingreso.dart';
import '../../../nucleo/ui/componentes/encabezado_de_marca.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/acceso_repositorio.dart';
import '../domain/reglas_acceso.dart';
import 'formulario_acceso_estado.dart';
import 'login_cliente_cubit.dart';

/// Ingreso del cliente: usuario, contraseña y una sola acción. Requiere red;
/// si falla, el aviso explica por qué y lo escrito se conserva.
class LoginClientePantalla extends StatelessWidget {
  const LoginClientePantalla({
    required this.alEntrar,
    required this.alCrearCuenta,
    this.nota,
    super.key,
  });

  final ValueChanged<SesionCliente> alEntrar;
  final VoidCallback alCrearCuenta;

  /// Nota de entorno bajo el formulario (la define el modo demo).
  final String? nota;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginClienteCubit(context.read<AccesoRepositorio>()),
      child: BlocListener<LoginClienteCubit, FormularioAccesoEstado>(
        listenWhen: (antes, ahora) => ahora.sesion != null,
        listener: (context, estado) {
          HapticaCampo.confirmacion();
          alEntrar(estado.sesion!);
        },
        child: _Formulario(alCrearCuenta: alCrearCuenta, nota: nota),
      ),
    );
  }
}

class _Formulario extends StatefulWidget {
  const _Formulario({required this.alCrearCuenta, this.nota});

  final VoidCallback alCrearCuenta;
  final String? nota;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  final _formulario = GlobalKey<FormState>();
  final _usuario = TextEditingController();
  final _contrasena = TextEditingController();
  bool _intentado = false;

  @override
  void dispose() {
    _usuario.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  void _enviar() {
    setState(() => _intentado = true);
    if (!(_formulario.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    context.read<LoginClienteCubit>().enviar(
      usuario: _usuario.text,
      contrasena: _contrasena.text,
    );
  }

  /// «Olvidé mi contraseña»: al terminar, deja el usuario en el campo para
  /// que solo falte escribir la contraseña nueva.
  Future<void> _recuperarAcceso() async {
    final usuario = await abrirRecuperarAcceso(
      context,
      app: AppCuenta.cliente,
      identificador: _usuario.text,
    );
    if (usuario != null && usuario.isNotEmpty && mounted) {
      _usuario.text = usuario;
      _contrasena.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<LoginClienteCubit>();
    return BlocBuilder<LoginClienteCubit, FormularioAccesoEstado>(
      builder: (context, estado) {
        final mensaje = estado.mensajeFallo(AppLocalizations.of(context));
        return PaginaIngreso(
          rol: RolApp.cliente,
          claves: const ClavesIngreso(
            usuario: Key('login-usuario'),
            contrasena: Key('login-contrasena'),
            ingresar: Key('login-ingresar'),
            recuperar: Key('login-recuperar'),
            registro: Key('login-crear-cuenta'),
          ),
          formulario: _formulario,
          autovalidar: _intentado,
          usuario: _usuario,
          contrasena: _contrasena,
          titulo: l10n.accesoIngresaCuenta,
          subtitulo: l10n.accesoSolicitaServicioSigueloVivo,
          etiquetaUsuario: l10n.accesoUsuario,
          etiquetaContrasena: l10n.accesoContrasena,
          validarUsuario: ReglasAcceso.usuarioOTelefono,
          validarContrasena: ReglasAcceso.contrasena,
          textoIngresar: l10n.accesoIngresar,
          textoRegistro: l10n.proveedorAccesoRegistrate,
          enviando: estado.enviando,
          enEspera: estado.enEspera,
          alIngresar: _enviar,
          alRecuperar: _recuperarAcceso,
          alRegistrar: widget.alCrearCuenta,
          mensaje: mensaje,
          tonoMensaje: estado.sinConexion ? TonoAviso.alerta : TonoAviso.error,
          iconoMensaje: estado.sinConexion ? Icons.wifi_off_rounded : null,
          errorUsuario: estado.porCampo[CampoAcceso.usuario],
          errorContrasena: estado.porCampo[CampoAcceso.contrasena],
          alEscribir: (_) => cubit.limpiarFallo(),
          nota: widget.nota,
        );
      },
    );
  }
}
