import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/cuenta_en_eliminacion_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import 'package:agroya/nucleo/auth/presentation/bloqueo_biometrico_widgets.dart';
import 'package:agroya/nucleo/ui/componentes/barra_acciones_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/acceso_cubit.dart';
import 'package:agroya/operador/acceso/presentation/lienzo_acceso_operador.dart';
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
        AccesoDentro(:final sesion) => construir(context, sesion),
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
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final e = widget.estado;
    final mensaje = e.mensaje;
    final enlace = TextButton.styleFrom(
      minimumSize: const Size(
        ObjetivoTactilCampo.guantes,
        ObjetivoTactilCampo.guantes,
      ),
      foregroundColor: paleta.acentoTexto,
    );
    return LienzoAccesoOperador(
      accion: BarraAccionesCampo(
        principal: BotonPrincipalMarketplace(
          key: const Key('ingreso-entrar'),
          texto: l10n.proveedorAccesoEntrar,
          alto: ObjetivoTactilCampo.guantes,
          enviando: e.enviando,
          textoEnviando: l10n.envioIngresando,
          onPressed: e.enEspera ? null : _entrar,
        ),
      ),
      child: Form(
        key: _clave,
        autovalidateMode: _intentado
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.proveedorAccesoEntraCuenta,
                style: texto.headlineMedium,
              ),
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                l10n.proveedorAccesoConUsuarioContrasena,
                style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
              ),
              const SizedBox(height: EspaciadoCampo.xl),
              AnimatedSwitcher(
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.media,
                ),
                switchInCurve: MovimientoCampo.entrada,
                switchOutCurve: MovimientoCampo.salida,
                child: mensaje == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        key: ValueKey(mensaje),
                        padding: const EdgeInsets.only(
                          bottom: EspaciadoCampo.l,
                        ),
                        child: Semantics(
                          liveRegion: true,
                          child: AvisoMarketplace(
                            mensaje: mensaje,
                            tono: e.sinConexion || e.sesionVencida
                                ? TonoAviso.alerta
                                : TonoAviso.error,
                            icono: e.sinConexion
                                ? Icons.wifi_off_rounded
                                : null,
                          ),
                        ),
                      ),
              ),
              CampoFormularioMarketplace(
                key: const Key('ingreso-usuario'),
                etiqueta: l10n.proveedorAccesoUsuario,
                controller: _usuario,
                enabled: !e.enviando,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                validator: (v) => (v ?? '').trim().isEmpty
                    ? l10n.proveedorAccesoEscribeUsuario
                    : null,
              ),
              const SizedBox(height: EspaciadoCampo.l),
              CampoFormularioMarketplace(
                key: const Key('ingreso-contrasena'),
                etiqueta: l10n.proveedorAccesoContrasena,
                controller: _contrasena,
                enabled: !e.enviando,
                obscureText: true,
                keyboardType: TextInputType.visiblePassword,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _entrar(),
                validator: (v) => (v ?? '').isEmpty
                    ? l10n.proveedorAccesoEscribeContrasena
                    : null,
              ),
              const SizedBox(height: EspaciadoCampo.xl),
              Center(
                child: TextButton(
                  key: const Key('ingreso-recuperar'),
                  style: enlace,
                  onPressed: e.enviando ? null : _recuperarAcceso,
                  child: Text(l10n.cuentaOlvideContrasena),
                ),
              ),
              if (widget.permiteRegistro) ...[
                const SizedBox(height: EspaciadoCampo.s),
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.accesoPrimeraVezAgroya,
                        style: texto.bodyMedium?.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                      TextButton(
                        key: const Key('ingreso-registro'),
                        style: enlace,
                        onPressed: e.enviando
                            ? null
                            : () => abrirRegistro(context),
                        child: Text(l10n.proveedorAccesoRegistrate),
                      ),
                    ],
                  ),
                ),
              ],
              if (widget.nota != null) ...[
                const SizedBox(height: EspaciadoCampo.l),
                AvisoMarketplace(mensaje: widget.nota!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
