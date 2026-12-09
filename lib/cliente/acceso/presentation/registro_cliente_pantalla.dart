import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import '../../../nucleo/auth/cuenta/presentation/cuenta_ya_registrada_pantalla.dart';
import '../../../nucleo/auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import '../../../nucleo/auth/cuenta/presentation/verificar_telefono_hoja.dart';
import '../../../nucleo/auth/presentation/pagina_acceso.dart';
import '../../../nucleo/legal/domain/legal.dart';
import '../../../nucleo/legal/presentation/bloque_legal_registro.dart';
import '../../../nucleo/legal/presentation/legal_cubit.dart';
import '../../../nucleo/marketplace/ui/aviso_marketplace.dart';
import '../../../nucleo/marketplace/ui/boton_principal_marketplace.dart';
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import '../../../nucleo/ui/componentes/barra_acciones_campo.dart';
import '../../../nucleo/ui/componentes/indicador_pasos_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/acceso_repositorio.dart';
import '../domain/reglas_acceso.dart';
import 'formulario_acceso_estado.dart';
import 'registro_cliente_cubit.dart';

/// Registro del cliente como asistente de dos pasos: «Tus datos» (quién eres
/// y cómo entras, con el correo de respaldo) y «Empresa» (opcional), que
/// cierra con la mayoría de edad y la aceptación de los términos y la
/// privacidad vigentes (`GET /api/legal/vigentes`) justo sobre «Crear
/// cuenta». La empresa viaja en la misma petición de registro, por eso la
/// cuenta se crea una sola vez, al final. Los errores del servidor regresan
/// al paso de su campo; sin red, el asistente conserva lo escrito.
class RegistroClientePantalla extends StatelessWidget {
  const RegistroClientePantalla({
    required this.alEntrar,
    required this.alVolver,
    super.key,
  });

  final ValueChanged<SesionCliente> alEntrar;
  final VoidCallback alVolver;

  /// `409 cuenta_ya_registrada`: explica que ya existe una cuenta y ofrece
  /// iniciar sesión (vuelve al ingreso) o recuperar el acceso.
  static void _avisarCuentaExistente(
    BuildContext context,
    String? tipoCuenta,
    VoidCallback irAlIngreso,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (rutaContext) => CuentaYaRegistradaPantalla(
          app: AppCuenta.cliente,
          tipoCuenta: tipoCuenta,
          alIniciarSesion: () {
            Navigator.of(rutaContext).pop();
            irAlIngreso();
          },
          alRecuperarAcceso: () async {
            await abrirRecuperarAcceso(rutaContext, app: AppCuenta.cliente);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              RegistroClienteCubit(context.read<AccesoRepositorio>()),
        ),
        BlocProvider(
          create: (context) =>
              LegalCubit(context.read<LegalRepositorio>())..cargar(),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<RegistroClienteCubit, FormularioAccesoEstado>(
            listenWhen: (antes, ahora) => ahora.sesion != null,
            listener: (context, estado) async {
              HapticaCampo.confirmacion();
              // La cuenta ya está creada y con sesión: se ofrece verificar el
              // teléfono con un código, sin obligar («Más tarde»).
              await ofrecerVerificarTelefono(context);
              if (context.mounted) alEntrar(estado.sesion!);
            },
          ),
          BlocListener<RegistroClienteCubit, FormularioAccesoEstado>(
            listenWhen: (antes, ahora) =>
                ahora.fallo == MotivoFalloAcceso.cuentaYaRegistrada &&
                antes.fallo != ahora.fallo,
            listener: (context, estado) =>
                _avisarCuentaExistente(context, estado.tipoCuenta, alVolver),
          ),
        ],
        child: _Formulario(alVolver: alVolver),
      ),
    );
  }
}

class _Formulario extends StatefulWidget {
  const _Formulario({required this.alVolver});

  final VoidCallback alVolver;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  static const _totalPasos = 2;

  final _claves = List.generate(_totalPasos, (_) => GlobalKey<FormState>());
  final _lista = ScrollController();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _usuario = TextEditingController();
  final _contrasena = TextEditingController();
  final _razonSocial = TextEditingController();
  final _documentoFiscal = TextEditingController();
  final _cargo = TextEditingController();
  final _correo = TextEditingController();

  int _paso = 0;
  int _pasoMostrado = 0;

  /// «Asociar a una empresa»: el registro es siempre de una persona; con el
  /// interruptor, además crea la empresa y deja a quien se registra como su
  /// contacto principal.
  bool _conEmpresa = false;
  bool _intentado = false;
  bool _mayorDeEdad = false;
  bool _aceptaLegal = false;

  @override
  void dispose() {
    _lista.dispose();
    _nombre.dispose();
    _telefono.dispose();
    _usuario.dispose();
    _contrasena.dispose();
    _razonSocial.dispose();
    _documentoFiscal.dispose();
    _cargo.dispose();
    _correo.dispose();
    super.dispose();
  }

  /// Paso del primer campo con error del servidor.
  static int _pasoDeErrores(Map<CampoAcceso, String> errores) {
    const delPrimero = {
      CampoAcceso.nombre,
      CampoAcceso.telefono,
      CampoAcceso.usuario,
      CampoAcceso.contrasena,
      CampoAcceso.correo,
    };
    return errores.keys.any(delPrimero.contains) ? 0 : _totalPasos - 1;
  }

  void _retroceder() => setState(() {
    _paso--;
    _intentado = false;
  });

  void _continuar() {
    setState(() => _intentado = true);
    // Valida solo los campos del paso; el formulario lleva el foco al primer
    // error.
    if (!(_claves[_paso].currentState?.validate() ?? false)) return;
    setState(() {
      _paso++;
      _intentado = false;
    });
  }

  void _enviar() {
    setState(() => _intentado = true);
    final formularioValido = _claves[_paso].currentState?.validate() ?? true;
    // Sin las versiones vigentes no se puede registrar: el bloque legal ya
    // muestra la carga, el error o la falta de red con «Reintentar».
    final vigentes = context.read<LegalCubit>().state.vigentes;
    if (!formularioValido ||
        vigentes == null ||
        !_mayorDeEdad ||
        !_aceptaLegal) {
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<RegistroClienteCubit>().enviar(
      DatosRegistroCliente(
        nombre: _nombre.text.trim(),
        telefono: _telefono.text.trim(),
        usuario: _usuario.text.trim(),
        contrasena: _contrasena.text,
        correo: _correo.text.trim(),
        aceptacion: AceptacionLegal.de(vigentes),
        tipo: _conEmpresa ? TipoCliente.empresa : TipoCliente.persona,
        razonSocial: _conEmpresa ? _razonSocial.text : null,
        documentoFiscal: _conEmpresa ? _documentoFiscal.text : null,
        cargo: _conEmpresa && _cargo.text.trim().isNotEmpty
            ? _cargo.text.trim()
            : null,
      ),
    );
  }

  Widget _pasoDatos(FormularioAccesoEstado estado) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<RegistroClienteCubit>();
    return Form(
      key: _claves[0],
      autovalidateMode: _intentado
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CampoFormularioMarketplace(
              key: const Key('registro-nombre'),
              etiqueta: t.accesoNombreCompleto,
              icono: Icons.person_outline_rounded,
              controller: _nombre,
              enabled: !estado.enviando,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              validator: ReglasAcceso.nombre,
              errorServidor: estado.porCampo[CampoAcceso.nombre],
              onChanged: (_) => cubit.campoEditado(CampoAcceso.nombre),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              key: const Key('registro-telefono'),
              etiqueta: t.accesoTelefono,
              icono: Icons.phone_outlined,
              controller: _telefono,
              enabled: !estado.enviando,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.telephoneNumber],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              ],
              validator: ReglasAcceso.telefono,
              errorServidor: estado.porCampo[CampoAcceso.telefono],
              onChanged: (_) => cubit.campoEditado(CampoAcceso.telefono),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              key: const Key('registro-usuario'),
              etiqueta: t.accesoUsuario,
              icono: Icons.account_circle_outlined,
              controller: _usuario,
              enabled: !estado.enviando,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newUsername],
              ayuda: t.accesoConQueVasEntrar,
              validator: ReglasAcceso.usuario,
              errorServidor: estado.porCampo[CampoAcceso.usuario],
              onChanged: (_) => cubit.campoEditado(CampoAcceso.usuario),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              key: const Key('registro-contrasena'),
              etiqueta: t.accesoContrasena,
              icono: Icons.lock_outline_rounded,
              controller: _contrasena,
              enabled: !estado.enviando,
              obscureText: true,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              ayuda: t.cuentaContrasenaMinimo(
                ReglasAcceso.largoMinimoContrasena,
              ),
              validator: ReglasAcceso.contrasenaNueva,
              errorServidor: estado.porCampo[CampoAcceso.contrasena],
              onChanged: (_) => cubit.campoEditado(CampoAcceso.contrasena),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              key: const Key('registro-correo'),
              etiqueta: t.registroCorreoEtiqueta,
              icono: Icons.mail_outline_rounded,
              controller: _correo,
              enabled: !estado.enviando,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              ayuda: t.registroCorreoAyuda,
              validator: validarCorreoRespaldo(t),
              errorServidor: estado.porCampo[CampoAcceso.correo],
              onChanged: (_) => cubit.campoEditado(CampoAcceso.correo),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pasoEmpresa(FormularioAccesoEstado estado) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<RegistroClienteCubit>();
    final legal = context.watch<LegalCubit>().state;
    return Form(
      key: _claves[1],
      autovalidateMode: _intentado
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            key: const Key('registro-empresa'),
            contentPadding: EdgeInsets.zero,
            value: _conEmpresa,
            onChanged: estado.enviando
                ? null
                : (v) => setState(() => _conEmpresa = v),
            title: Text(t.registroEmpresaInterruptor),
            subtitle: Text(t.registroEmpresaAyuda),
          ),
          if (_conEmpresa) ...[
            const SizedBox(height: EspaciadoCampo.m),
            CampoFormularioMarketplace(
              key: const Key('registro-razon-social'),
              etiqueta: t.registroEmpresaRazon,
              icono: Icons.business_outlined,
              controller: _razonSocial,
              enabled: !estado.enviando,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: ReglasAcceso.razonSocial,
              errorServidor: estado.porCampo[CampoAcceso.razonSocial],
              onChanged: (_) => cubit.campoEditado(CampoAcceso.razonSocial),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              key: const Key('registro-documento-fiscal'),
              etiqueta: t.registroEmpresaDocumento,
              icono: Icons.badge_outlined,
              controller: _documentoFiscal,
              enabled: !estado.enviando,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: ReglasAcceso.documentoFiscal,
              errorServidor: estado.porCampo[CampoAcceso.documentoFiscal],
              onChanged: (_) => cubit.campoEditado(CampoAcceso.documentoFiscal),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              key: const Key('registro-cargo'),
              etiqueta: t.registroEmpresaCargo,
              controller: _cargo,
              enabled: !estado.enviando,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: EspaciadoCampo.m),
            AvisoMarketplace(mensaje: t.registroEmpresaContactoNota),
          ],
          const SizedBox(height: EspaciadoCampo.xl),
          BloqueLegalRegistro(
            estado: legal,
            mayorDeEdad: _mayorDeEdad,
            aceptaLegal: _aceptaLegal,
            mostrarFaltantes: _intentado,
            habilitado: !estado.enviando,
            errorMayorDeEdad: estado.porCampo[CampoAcceso.mayorDeEdad],
            errorLegal: estado.porCampo[CampoAcceso.aceptaLegal],
            alReintentar: context.read<LegalCubit>().cargar,
            alCambiarMayorDeEdad: (v) {
              setState(() => _mayorDeEdad = v);
              cubit.campoEditado(CampoAcceso.mayorDeEdad);
            },
            alCambiarAceptaLegal: (v) {
              setState(() => _aceptaLegal = v);
              cubit.campoEditado(CampoAcceso.aceptaLegal);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    const margen = EspaciadoCampo.xl;
    final etiquetas = [
      t.registroClientePasoDatos,
      t.registroClientePasoEmpresa,
    ];
    final apoyos = [t.registroClienteApoyoDatos, t.registroClienteApoyoEmpresa];
    final ultimo = _paso == _totalPasos - 1;
    return BlocConsumer<RegistroClienteCubit, FormularioAccesoEstado>(
      // `422 version_legal_desactualizada`: se muestran las vigentes nuevas y
      // se desmarca la aceptación para que la persona las revise. Un error
      // por campo devuelve al paso donde está el campo.
      listenWhen: (antes, ahora) =>
          (ahora.vigentesNuevas != null &&
              ahora.vigentesNuevas != antes.vigentesNuevas) ||
          (ahora.porCampo.isNotEmpty && ahora.porCampo != antes.porCampo),
      listener: (context, estado) {
        if (estado.vigentesNuevas != null) {
          context.read<LegalCubit>().cambiaron(estado.vigentesNuevas!);
          setState(() => _aceptaLegal = false);
        }
        if (estado.porCampo.isNotEmpty) {
          setState(() => _paso = _pasoDeErrores(estado.porCampo));
        }
      },
      builder: (context, estado) {
        final mensaje = estado.mensajeFallo(t);
        if (_pasoMostrado != _paso) {
          // Cada paso empieza arriba.
          _pasoMostrado = _paso;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_lista.hasClients) _lista.jumpTo(0);
          });
        }
        return PopScope(
          // El gesto de volver retrocede un paso; en el primero cierra.
          canPop: false,
          onPopInvokedWithResult: (salio, _) {
            if (salio || estado.enviando) return;
            if (_paso > 0) {
              _retroceder();
            } else {
              widget.alVolver();
            }
          },
          child: Scaffold(
            backgroundColor: paleta.fondo,
            body: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: PaginaAcceso.anchoFormulario + 2 * margen,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Cabecera(
                        paso: _paso,
                        etiquetas: etiquetas,
                        enviando: estado.enviando,
                        alRetroceder: _retroceder,
                        alCerrar: widget.alVolver,
                      ),
                      Expanded(
                        child: ListView(
                          key: const Key('registro-cliente-lista'),
                          controller: _lista,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(
                            margen,
                            EspaciadoCampo.xl,
                            margen,
                            EspaciadoCampo.xl,
                          ),
                          children: [
                            Semantics(
                              liveRegion: true,
                              header: true,
                              label: t.proveedorAccesoPaso(
                                _paso + 1,
                                _totalPasos,
                                etiquetas[_paso],
                              ),
                              excludeSemantics: true,
                              child: Text(
                                etiquetas[_paso],
                                style: texto.headlineMedium,
                              ),
                            ),
                            const SizedBox(height: EspaciadoCampo.s),
                            Text(
                              apoyos[_paso],
                              style: texto.bodyLarge?.copyWith(
                                color: paleta.textoSecundario,
                              ),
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
                                          tono: estado.sinConexion
                                              ? TonoAviso.alerta
                                              : TonoAviso.error,
                                          icono: estado.sinConexion
                                              ? Icons.wifi_off_rounded
                                              : null,
                                        ),
                                      ),
                                    ),
                            ),
                            if (_paso == 0)
                              _pasoDatos(estado)
                            else
                              _pasoEmpresa(estado),
                          ],
                        ),
                      ),
                      BarraAccionesCampo(
                        principal: BotonPrincipalMarketplace(
                          key: ultimo
                              ? const Key('registro-crear')
                              : const Key('registro-continuar'),
                          texto: ultimo
                              ? t.accesoCrearCuenta
                              : t.registroClienteContinuar,
                          alto: ObjetivoTactilCampo.guantes,
                          enviando: estado.enviando,
                          textoEnviando: t.envioCreandoCuenta,
                          onPressed: ultimo ? _enviar : _continuar,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Cabecera del asistente, la misma fila del registro del operador: flecha
/// del paso anterior (desde el segundo paso), título con «N de M» en mono y
/// la ✕ que cierra el registro; debajo, el indicador de pasos. Con el texto
/// muy grande el título baja a su propia línea y el indicador queda en barras.
class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.paso,
    required this.etiquetas,
    required this.enviando,
    required this.alRetroceder,
    required this.alCerrar,
  });

  final int paso;
  final List<String> etiquetas;
  final bool enviando;
  final VoidCallback alRetroceder;
  final VoidCallback alCerrar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    const margen = EspaciadoCampo.xl;
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    const tamano = BoxConstraints.tightFor(
      width: ObjetivoTactilCampo.guantes,
      height: ObjetivoTactilCampo.guantes,
    );
    final atras = paso == 0
        ? null
        : IconButton(
            key: const Key('registro-cliente-atras'),
            tooltip: l10n.proveedorAccesoPasoAnterior,
            constraints: tamano,
            onPressed: enviando ? null : alRetroceder,
            icon: const Icon(Icons.arrow_back_rounded),
          );
    final cerrar = IconButton(
      key: const Key('registro-cliente-cerrar'),
      tooltip: l10n.proveedorRegistroCerrar,
      constraints: tamano,
      onPressed: enviando ? null : alCerrar,
      icon: const Icon(Icons.close_rounded),
    );
    final titulo = Semantics(
      header: true,
      child: Text(
        l10n.registroClienteTitulo,
        style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
      ),
    );
    final cuenta = l10n.proveedorRegistroPasoDe(paso + 1, etiquetas.length);
    final pasoDe = ExcludeSemantics(
      child: Text(
        ampliado ? '$cuenta · ${etiquetas[paso]}' : cuenta,
        style: TipografiaCampo.metadato.copyWith(color: paleta.textoSecundario),
      ),
    );
    const margenTexto = EdgeInsets.symmetric(horizontal: margen);
    return Padding(
      padding: const EdgeInsets.only(top: EspaciadoCampo.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.xs),
            child: Row(
              children: [
                atras ?? const SizedBox(width: margen - EspaciadoCampo.xs),
                if (ampliado)
                  Expanded(child: pasoDe)
                else ...[
                  Expanded(child: titulo),
                  const SizedBox(width: EspaciadoCampo.s),
                  pasoDe,
                ],
                cerrar,
              ],
            ),
          ),
          if (ampliado) Padding(padding: margenTexto, child: titulo),
          const SizedBox(height: EspaciadoCampo.xs),
          Padding(
            padding: margenTexto,
            child: IndicadorPasosCampo(
              pasos: etiquetas,
              actual: paso,
              soloBarras: ampliado,
            ),
          ),
        ],
      ),
    );
  }
}
