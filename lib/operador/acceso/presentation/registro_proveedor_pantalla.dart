import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/cuenta_ya_registrada_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/verificacion_celular_registro.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/legal/presentation/bloque_legal_registro.dart';
import 'package:agroya/nucleo/legal/presentation/legal_cubit.dart';
import 'package:agroya/nucleo/ui/componentes/barra_acciones_campo.dart';
import 'package:agroya/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agroya/nucleo/ui/componentes/capa_enviando_campo.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/operador/acceso/presentation/lienzo_acceso_operador.dart';
import 'package:agroya/nucleo/ui/componentes/indicador_pasos_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/acceso_cubit.dart';
import 'package:agroya/operador/acceso/presentation/registro_cubit.dart';
import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/permisos/presentation/asegurar_permiso.dart';

/// Abre el alta del operador independiente sobre el ingreso. Al terminar, la
/// sesión ya quedó iniciada y la puerta de acceso muestra la app.
Future<void> abrirRegistro(BuildContext context) {
  final acceso = context.read<AccesoCubit>();
  final repoAcceso = context.read<AccesoProveedorRepositorio>();
  final drones = context.read<RegistroDronesRepositorio>();
  final selector = context.read<SelectorImagen>();
  final l10n = AppLocalizations.of(context);
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider(
        create: (_) => RegistroCubit(
          acceso: repoAcceso,
          drones: drones,
          selector: selector,
          l10n: l10n,
        ),
        child: RegistroProveedorPantalla(
          alTerminar: () {
            Navigator.of(context).popUntil((r) => r.isFirst);
            acceso.alRegistrarse();
          },
        ),
      ),
    ),
  );
}

/// El alta del operador independiente en tres pasos: sus datos (con el
/// correo de respaldo), su dron y las fotos del dron; antes de
/// «Crear cuenta», en el último paso, la mayoría de edad y la aceptación de
/// los términos y la privacidad vigentes, que se cargan al abrir el registro
/// (`GET /api/legal/vigentes`). Un administrador lo aprueba antes de que
/// pueda ver solicitudes.
///
/// Con el lenguaje de «Publicar solicitud» del cliente: cabecera con la
/// flecha del paso anterior a la izquierda, el título y «N de 3», y la ✕ que
/// cierra el registro a la derecha; debajo el indicador de pasos
/// ([IndicadorPasosCampo]); y una sola acción principal anclada al pie.
class RegistroProveedorPantalla extends StatefulWidget {
  const RegistroProveedorPantalla({required this.alTerminar, super.key});

  final VoidCallback alTerminar;

  @override
  State<RegistroProveedorPantalla> createState() =>
      _RegistroProveedorPantallaState();
}

class _RegistroProveedorPantallaState extends State<RegistroProveedorPantalla> {
  AppLocalizations get l10n => AppLocalizations.of(context);

  List<String> _titulos(BuildContext context) => [
    l10n.proveedorAccesoDatosPersonales,
    l10n.proveedorAccesoEquipo,
    l10n.proveedorAccesoFotosDelDron,
  ];
  List<String> _apoyos(BuildContext context) => [
    l10n.proveedorAccesoAsiIdentificamosContactanLos,
    l10n.proveedorAccesoDronVehiculoRevisamosAntes,
    l10n.proveedorAccesoFrontalLateralPlacaSerie,
  ];
  List<String> get _etiquetasPasos => [
    l10n.proveedorRegistroPasoDatos,
    l10n.proveedorRegistroPasoDron,
    l10n.proveedorRegistroPasoFotos,
  ];
  final _claves = List.generate(2, (_) => GlobalKey<FormState>());
  int _pasoMostrado = 0;
  final _lista = ScrollController();

  final _nombres = TextEditingController();
  final _apellidos = TextEditingController();
  final _documento = TextEditingController();
  final _nacimiento = TextEditingController();
  final _usuario = TextEditingController();
  final _contrasena = TextEditingController();
  final _marca = TextEditingController();
  final _modelo = TextEditingController();
  final _serie = TextEditingController();
  final _anio = TextEditingController();
  final _capacidad = TextEditingController();
  final _pasada = TextEditingController();
  final _correo = TextEditingController();

  DateTime? _fechaNacimiento;

  /// Celular verificado por WhatsApp y su token (ADR 0071): el registro
  /// empieza por ahí y la cuenta no se crea sin ellos. Solo en memoria.
  String? _telefonoVerificado;
  String? _tokenDeVerificacion;
  bool _verificacionVencida = false;

  /// Versiones legales vigentes; se piden al abrir el registro para que
  /// estén listas al llegar al último paso.
  late final LegalCubit _legal;
  bool _mayorDeEdad = false;
  bool _aceptaLegal = false;
  bool _intentoCrear = false;

  @override
  void initState() {
    super.initState();
    _legal = LegalCubit(context.read<LegalRepositorio>())..cargar();
  }

  @override
  void dispose() {
    _lista.dispose();
    _legal.close();
    for (final c in [
      _nombres,
      _apellidos,
      _documento,
      _nacimiento,
      _usuario,
      _contrasena,
      _marca,
      _modelo,
      _serie,
      _anio,
      _capacidad,
      _pasada,
      _correo,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _obligatorio(String? v) => (v ?? '').trim().isEmpty
      ? AppLocalizations.of(context).proveedorAccesoDatoObligatorio
      : null;

  String? _decimal(String? v) {
    final d = Decimal.tryParse((v ?? '').trim().replaceAll(',', '.'));
    return d == null || d <= Decimal.zero
        ? AppLocalizations.of(context).proveedorAccesoNumeroMayorCero
        : null;
  }

  Future<DateTime?> _elegirFecha({
    required DateTime inicial,
    required DateTime primera,
    required DateTime ultima,
  }) => showDatePicker(
    context: context,
    initialDate: inicial,
    firstDate: primera,
    lastDate: ultima,
    helpText: AppLocalizations.of(context).proveedorAccesoEligeFecha,
  );

  String _texto(DateTime f) =>
      '${f.day.toString().padLeft(2, '0')}/'
      '${f.month.toString().padLeft(2, '0')}/${f.year}';

  /// El paso que se muestra sale del estado del cubit: los datos mientras la
  /// cuenta no existe; el dron y las fotos (opcionales) después.
  static int _pasoDe(RegistroEstado e) => switch (e.paso) {
    PasoRegistro.cuenta || PasoRegistro.sesion => 0,
    PasoRegistro.dron => 1,
    _ => 2,
  };

  void _siguiente(RegistroEstado estado) {
    final paso = _pasoDe(estado);
    if (paso == 0) {
      if (!(_claves[0].currentState?.validate() ?? false) ||
          _fechaNacimiento == null) {
        setState(() => _intentoCrear = true);
        return;
      }
      // Crear la cuenta exige las dos casillas y las versiones vigentes; si
      // la cuenta ya se creó y se reintenta el inicio de sesión, ya no.
      if (estado.paso == PasoRegistro.cuenta &&
          (_legal.state.vigentes == null || !_mayorDeEdad || !_aceptaLegal)) {
        setState(() => _intentoCrear = true);
        return;
      }
      _crearCuenta();
    } else if (paso == 1) {
      if (!(_claves[1].currentState?.validate() ?? false)) return;
      context.read<RegistroCubit>().guardarDron(_dron());
    } else {
      context.read<RegistroCubit>().guardarFotos();
    }
  }

  void _crearCuenta() {
    final persona = DatosPersona(
      nombres: _nombres.text,
      apellidos: _apellidos.text,
      documentoIdentidad: _documento.text,
      fechaNacimiento: _fechaNacimiento!,
      telefono: _telefonoVerificado ?? '',
      tokenDeVerificacion: _tokenDeVerificacion,
      usuario: _usuario.text,
      contrasena: _contrasena.text,
      correo: _correo.text.trim(),
      aceptacion: AceptacionLegal(
        terminosVersion: _legal.state.vigentes?.terminos.version ?? '',
        privacidadVersion: _legal.state.vigentes?.privacidad.version ?? '',
      ),
    );
    context.read<RegistroCubit>().crearCuenta(persona);
  }

  DatosDron _dron() => DatosDron(
    marca: _marca.text,
    modelo: _modelo.text,
    numeroSerie: _serie.text,
    anio: int.tryParse(_anio.text.trim()),
    capacidadTanqueL: Decimal.parse(
      _capacidad.text.trim().replaceAll(',', '.'),
    ),
    anchoPasadaM: Decimal.parse(_pasada.text.trim().replaceAll(',', '.')),
  );

  Widget _campo(
    String etiqueta,
    TextEditingController c, {
    FormFieldValidator<String>? validator,
    TextInputType? teclado,
    bool oculto = false,
    String? errorServidor,
    TextCapitalization mayusculas = TextCapitalization.words,
    String? ayuda,
    List<TextInputFormatter>? formatos,
    IconData? icono,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
    child: CampoFormularioMarketplace(
      etiqueta: etiqueta,
      icono: icono,
      controller: c,
      validator: validator ?? _obligatorio,
      keyboardType: teclado,
      obscureText: oculto,
      errorServidor: errorServidor,
      textCapitalization: mayusculas,
      ayuda: ayuda,
      inputFormatters: formatos,
      textInputAction: TextInputAction.next,
    ),
  );

  Widget _fecha(
    String etiqueta,
    TextEditingController c,
    DateTime? valor,
    Future<void> Function() elegir, {
    bool obligatoria = true,
    IconData? icono,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
    child: Semantics(
      button: true,
      label: l10n.proveedorAccesoCampoFecha(
        etiqueta,
        valor == null ? l10n.proveedorAccesoSinElegir : _texto(valor),
      ),
      child: InkWell(
        onTap: elegir,
        borderRadius: BorderRadius.circular(RadioCampo.media),
        child: IgnorePointer(
          child: CampoFormularioMarketplace(
            etiqueta: etiqueta,
            icono: icono,
            controller: c,
            validator: (_) => obligatoria && valor == null
                ? l10n.proveedorAccesoEligeUnaFecha
                : null,
          ),
        ),
      ),
    ),
  );

  Widget _pasoPersona(Map<String, String> errores) => Form(
    key: _claves[0],
    child: Column(
      children: [
        _campo(
          l10n.proveedorAccesoNombres,
          _nombres,
          icono: Icons.person_outline_rounded,
        ),
        _campo(
          l10n.proveedorAccesoApellidos,
          _apellidos,
          icono: Icons.person_outline_rounded,
        ),
        _campo(
          l10n.proveedorAccesoCarnetIdentidad,
          _documento,
          icono: Icons.badge_outlined,
          teclado: TextInputType.text,
          errorServidor: errores['documento_identidad'],
          mayusculas: TextCapitalization.characters,
        ),
        _fecha(
          l10n.proveedorAccesoFechaNacimiento,
          _nacimiento,
          _fechaNacimiento,
          () async {
            final f = await _elegirFecha(
              inicial: DateTime(1990),
              primera: DateTime(1940),
              ultima: DateTime.now().subtract(const Duration(days: 365 * 18)),
            );
            if (f != null) {
              setState(() {
                _fechaNacimiento = f;
                _nacimiento.text = _texto(f);
              });
            }
          },
          icono: Icons.calendar_today_outlined,
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
          child: CelularVerificadoFila(telefono: _telefonoVerificado ?? ''),
        ),
        _campo(
          l10n.proveedorAccesoUsuario,
          _usuario,
          icono: Icons.alternate_email_rounded,
          errorServidor: errores['username'],
          mayusculas: TextCapitalization.none,
          ayuda: l10n.proveedorAccesoConEsteUsuarioEntras,
        ),
        _campo(
          l10n.proveedorAccesoContrasena,
          _contrasena,
          icono: Icons.lock_outline_rounded,
          oculto: true,
          errorServidor: errores['password'],
          mayusculas: TextCapitalization.none,
          ayuda: l10n.cuentaContrasenaMinimo(ReglasContrasena.largoMinimo),
          validator: ReglasContrasena.validarNueva,
        ),
        _campo(
          l10n.registroCorreoEtiqueta,
          _correo,
          icono: Icons.mail_outline_rounded,
          teclado: TextInputType.emailAddress,
          errorServidor: errores['email'],
          mayusculas: TextCapitalization.none,
          ayuda: l10n.registroCorreoAyuda,
          validator: validarCorreoRespaldo(l10n),
        ),
      ],
    ),
  );

  /// Mayoría de edad y aceptación legal, al pie del último paso, mientras la
  /// cuenta no se haya creado.
  Widget _bloqueLegal(RegistroEstado estado) {
    final errores = estado.erroresPorCampo;
    return BlocBuilder<LegalCubit, EstadoLegal>(
      bloc: _legal,
      builder: (context, legal) => Padding(
        padding: const EdgeInsets.only(top: EspaciadoCampo.xl),
        child: BloqueLegalRegistro(
          titulo: AppLocalizations.of(context).registroLegalTitulo,
          estado: legal,
          mayorDeEdad: _mayorDeEdad,
          aceptaLegal: _aceptaLegal,
          mostrarFaltantes: _intentoCrear,
          habilitado: !estado.enviando,
          errorMayorDeEdad: errores['mayor_de_edad'],
          errorLegal:
              errores['acepta_terminos_version'] ??
              errores['acepta_privacidad_version'],
          alReintentar: _legal.cargar,
          alCambiarMayorDeEdad: (v) => setState(() => _mayorDeEdad = v),
          alCambiarAceptaLegal: (v) => setState(() => _aceptaLegal = v),
        ),
      ),
    );
  }

  Widget _pasoDron(Map<String, String> errores) => Form(
    key: _claves[1],
    child: Column(
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: EspaciadoCampo.m),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ChipEstadoMarketplace(
              etiqueta: l10n.proveedorAccesoRevisionTerminarRegistro,
              tono: TonoEstado.info,
              icono: Icons.hourglass_top_rounded,
            ),
          ),
        ),
        _campo(
          l10n.proveedorAccesoMarca,
          _marca,
          icono: Icons.precision_manufacturing_outlined,
        ),
        _campo(
          l10n.proveedorAccesoModelo,
          _modelo,
          icono: Icons.category_outlined,
        ),
        _campo(
          l10n.proveedorAccesoNumeroSerie,
          _serie,
          icono: Icons.pin_outlined,
          errorServidor: errores['numero_serie'],
          mayusculas: TextCapitalization.characters,
        ),
        _campo(
          l10n.proveedorAccesoAnoOpcional,
          _anio,
          icono: Icons.event_outlined,
          teclado: TextInputType.number,
          validator: (_) => null,
        ),
        _campo(
          l10n.proveedorAccesoCapacidadDelTanqueLitros,
          _capacidad,
          icono: Icons.water_drop_outlined,
          validator: _decimal,
          teclado: const TextInputType.numberWithOptions(decimal: true),
        ),
        _campo(
          l10n.proveedorAccesoAnchoPasadaMetros,
          _pasada,
          icono: Icons.straighten_outlined,
          validator: _decimal,
          teclado: const TextInputType.numberWithOptions(decimal: true),
        ),
      ],
    ),
  );

  /// `409 cuenta_ya_registrada`: explica que ya existe una cuenta y manda al
  /// ingreso (o a recuperar el acceso). Al iniciar sesión, la app continúa
  /// donde quedó el registro según `siguiente_paso`.
  void _avisarCuentaExistente(String? tipoCuenta) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (rutaContext) => CuentaYaRegistradaPantalla(
          app: AppCuenta.proveedor,
          tipoCuenta: tipoCuenta,
          alIniciarSesion: () =>
              Navigator.of(rutaContext).popUntil((r) => r.isFirst),
          alRecuperarAcceso: () async {
            await abrirRecuperarAcceso(rutaContext, app: AppCuenta.proveedor);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        // El token del celular venció o se usó: se verifica otra vez.
        BlocListener<RegistroCubit, RegistroEstado>(
          listenWhen: (a, b) => b.verificarTelefono && !a.verificarTelefono,
          listener: (context, e) => setState(() {
            _tokenDeVerificacion = null;
            _telefonoVerificado = null;
            _verificacionVencida = true;
          }),
        ),
        BlocListener<RegistroCubit, RegistroEstado>(
          listenWhen: (a, b) => b.cuentaExistente && !a.cuentaExistente,
          listener: (context, e) =>
              _avisarCuentaExistente(e.tipoCuentaExistente),
        ),
        // `422 version_legal_desactualizada`: se muestran las vigentes
        // nuevas y se desmarca la aceptación para que la persona las revise.
        BlocListener<RegistroCubit, RegistroEstado>(
          listenWhen: (a, b) =>
              b.vigentesNuevas != null && b.vigentesNuevas != a.vigentesNuevas,
          listener: (context, e) {
            _legal.cambiaron(e.vigentesNuevas!);
            setState(() => _aceptaLegal = false);
          },
        ),
      ],
      child: _consumidor(context),
    );
  }

  Widget _consumidor(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    return BlocConsumer<RegistroCubit, RegistroEstado>(
      listener: (context, e) {},
      builder: (context, estado) {
        if (_tokenDeVerificacion == null &&
            estado.paso == PasoRegistro.cuenta) {
          return VerificacionCelularRegistro(
            rol: RolApp.operador,
            aviso: _verificacionVencida ? l10n.verifWaTokenVencido : null,
            alCerrar: () => Navigator.of(context).pop(),
            alVerificado: (telefono, token) => setState(() {
              _telefonoVerificado = telefono;
              _tokenDeVerificacion = token;
              _verificacionVencida = false;
            }),
          );
        }
        final paso = _pasoDe(estado);
        final cuentaCreada = paso > 0;
        final errores = estado.erroresPorCampo;
        final paleta = context.paleta;
        const margen = EspaciadoCampo.xl;
        if (_pasoMostrado != paso) {
          // Cada paso empieza arriba: la lista no arrastra el desplazamiento
          // del paso anterior.
          _pasoMostrado = paso;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_lista.hasClients) _lista.jumpTo(0);
          });
        }
        final faltanFotos = paso == 2 && !estado.fotosObligatoriasListas;
        if (estado.terminado) {
          return Scaffold(body: _Listo(alTerminar: widget.alTerminar));
        }
        return PantallaEnviandoCampo(
          key: const Key('registro-operador-enviando'),
          enviando: estado.enviando,
          mensaje: l10n.envioCreandoCuenta,
          child: PopScope(
            // Con la cuenta creada ya no se vuelve a los datos.
            canPop: !cuentaCreada && !estado.enviando,
            child: LienzoAccesoOperador(
              desplazable: false,
              child: SafeArea(
                top: false,
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: EspaciadoCampo.m),
                    _Cabecera(
                      paso: paso,
                      etiquetas: _etiquetasPasos,
                      enviando: estado.enviando,
                      cuentaCreada: cuentaCreada,
                      alCerrar: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: ListView(
                        key: const Key('registro-operador-lista'),
                        controller: _lista,
                        padding: EdgeInsets.fromLTRB(
                          margen,
                          EspaciadoCampo.xl,
                          margen,
                          EspaciadoCampo.xl,
                        ),
                        children: [
                          Semantics(
                            liveRegion: true,
                            header: true,
                            label: l10n.proveedorAccesoPaso(
                              paso + 1,
                              _titulos(context).length,
                              _titulos(context)[paso],
                            ),
                            excludeSemantics: true,
                            child: Text(
                              _titulos(context)[paso],
                              style: texto.headlineMedium,
                            ),
                          ),
                          const SizedBox(height: EspaciadoCampo.s),
                          Text(
                            _apoyos(context)[paso],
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
                            child: estado.mensaje == null
                                ? const SizedBox(width: double.infinity)
                                : Padding(
                                    key: ValueKey(estado.mensaje),
                                    padding: const EdgeInsets.only(
                                      bottom: EspaciadoCampo.l,
                                    ),
                                    child: Semantics(
                                      liveRegion: true,
                                      child: AvisoMarketplace(
                                        mensaje: estado.mensaje!,
                                        tono: TonoAviso.error,
                                      ),
                                    ),
                                  ),
                          ),
                          switch (paso) {
                            0 => _pasoPersona(errores),
                            1 => _pasoDron(errores),
                            _ => _PasoFotos(estado: estado),
                          },
                          if (paso == 0 && estado.paso == PasoRegistro.cuenta)
                            _bloqueLegal(estado),
                        ],
                      ),
                    ),
                    BarraAccionesCampo(
                      margenHorizontal: margen,
                      secundaria: cuentaCreada
                          ? BotonSecundarioCampo(
                              key: const Key('registro-operador-despues'),
                              texto: l10n.registroOperadorAgregarDespues,
                              onPressed: estado.enviando
                                  ? null
                                  : context.read<RegistroCubit>().omitir,
                            )
                          : null,
                      nota: faltanFotos
                          ? Text(
                              l10n.proveedorAccesoFaltanLasFotosObligatorias,
                              style: texto.bodyMedium?.copyWith(
                                color: paleta.textoSecundario,
                              ),
                            )
                          : null,
                      principal: BotonPrincipalMarketplace(
                        key: const Key('registro-operador-continuar'),
                        texto: switch (paso) {
                          0 when estado.paso == PasoRegistro.sesion =>
                            l10n.proveedorAccesoReintentar,
                          0 => l10n.proveedorAccesoCrearCuenta,
                          1 => l10n.registroOperadorGuardarDron,
                          _ => l10n.registroOperadorGuardarFotos,
                        },
                        alto: ObjetivoTactilCampo.guantes,
                        enviando: estado.enviando,
                        textoEnviando: l10n.envioCreandoCuenta,
                        onPressed: faltanFotos
                            ? null
                            : () => _siguiente(estado),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Cabecera del registro, la misma fila de «Publicar solicitud» del cliente:
/// la flecha del paso anterior a la izquierda (desde el segundo paso), el
/// título «Registro de operador» con «N de 3» en mono y la ✕ que cierra el
/// registro a la derecha; debajo, el indicador de pasos. Con el texto muy
/// grande el título baja a su propia línea y el indicador queda en barras.
class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.paso,
    required this.etiquetas,
    required this.enviando,
    required this.cuentaCreada,
    required this.alCerrar,
  });

  final int paso;
  final List<String> etiquetas;
  final bool enviando;
  final bool cuentaCreada;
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
    final cerrar = IconButton(
      key: const Key('registro-operador-cerrar'),
      tooltip: l10n.proveedorRegistroCerrar,
      constraints: tamano,
      onPressed: enviando ? null : alCerrar,
      icon: const Icon(Icons.close_rounded),
    );
    final sinCerrar = SizedBox(width: margen - EspaciadoCampo.xs);
    final titulo = Semantics(
      header: true,
      child: Text(
        l10n.proveedorAccesoRegistroOperador,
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
    final margenTexto = EdgeInsets.symmetric(horizontal: margen);
    return Padding(
      padding: const EdgeInsets.only(top: EspaciadoCampo.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.xs),
            child: Row(
              children: [
                SizedBox(width: margen - EspaciadoCampo.xs),
                if (ampliado)
                  Expanded(child: pasoDe)
                else ...[
                  Expanded(child: titulo),
                  const SizedBox(width: EspaciadoCampo.s),
                  pasoDe,
                ],
                if (cuentaCreada) sinCerrar else cerrar,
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

class _PasoFotos extends StatelessWidget {
  const _PasoFotos({required this.estado});

  final RegistroEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final cubit = context.read<RegistroCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.proveedorAccesoAdministradorLasRevisaAntes,
          style: texto.bodyLarge,
        ),
        const SizedBox(height: EspaciadoCampo.l),
        if (estado.fotoError != null) ...[
          AvisoMarketplace(mensaje: estado.fotoError!, tono: TonoAviso.error),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        for (final tipo in TipoFotoDron.values.where((t) => t.obligatoria)) ...[
          _TarjetaFoto(
            tipo: tipo,
            bytes: estado.fotos[tipo],
            cargando: estado.fotoCargando == tipo,
            alCamara: () async {
              if (await asegurarPermiso(context, PermisoApp.camara)) {
                cubit.elegirFoto(tipo, deGaleria: false);
              }
            },
            alGaleria: () => cubit.elegirFoto(tipo, deGaleria: true),
            alQuitar: () => cubit.quitarFoto(tipo),
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ],
      ],
    );
  }
}

class _TarjetaFoto extends StatelessWidget {
  const _TarjetaFoto({
    required this.tipo,
    required this.bytes,
    required this.cargando,
    required this.alCamara,
    required this.alGaleria,
    required this.alQuitar,
  });

  final TipoFotoDron tipo;
  final Uint8List? bytes;
  final bool cargando;
  final VoidCallback alCamara;
  final VoidCallback alGaleria;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final lista = bytes != null;
    return SuperficieMarketplace(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.proveedorAccesoFoto(tipo.etiqueta.toLowerCase()),
                  style: texto.titleMedium,
                ),
              ),
              if (lista)
                ChipEstadoMarketplace(
                  etiqueta: l10n.proveedorAccesoLista,
                  tono: TonoEstado.exito,
                  icono: Icons.check_circle_rounded,
                )
              else
                ChipEstadoMarketplace(
                  etiqueta: l10n.proveedorAccesoFalta,
                  tono: TonoEstado.alerta,
                  icono: Icons.add_a_photo_outlined,
                ),
            ],
          ),
          if (lista) ...[
            const SizedBox(height: EspaciadoCampo.s),
            ClipRRect(
              borderRadius: BorderRadius.circular(RadioCampo.chip),
              child: Image.memory(
                bytes!,
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: l10n.proveedorAccesoFotoDelDron(
                  tipo.etiqueta.toLowerCase(),
                ),
              ),
            ),
          ],
          const SizedBox(height: EspaciadoCampo.s),
          Wrap(
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.s,
            children: [
              BotonSecundarioCampo(
                icono: Icons.photo_camera_outlined,
                onPressed: cargando ? null : alCamara,
                texto: lista
                    ? l10n.proveedorAccesoTomarOtra
                    : l10n.proveedorAccesoCamara,
              ),
              BotonSecundarioCampo(
                icono: Icons.photo_library_outlined,
                onPressed: cargando ? null : alGaleria,
                texto: l10n.proveedorAccesoGaleria,
              ),
              if (lista)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      ObjetivoTactilCampo.guantes,
                      ObjetivoTactilCampo.guantes,
                    ),
                  ),
                  onPressed: alQuitar,
                  child: Text(l10n.proveedorAccesoQuitar),
                ),
            ],
          ),
          if (cargando)
            const Padding(
              padding: EdgeInsets.only(top: EspaciadoCampo.s),
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }
}

class _Listo extends StatelessWidget {
  const _Listo({required this.alTerminar});

  final VoidCallback alTerminar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(margen),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Estado final con el círculo green-100 de 96 de las
                    // páginas del perfil: ícono, título y detalle centrados.
                    Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: paleta.acentoContenedor,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension:
                              ObjetivoTactilCampo.campo + EspaciadoCampo.xl,
                          child: Icon(
                            Icons.hourglass_top_rounded,
                            size: ObjetivoTactilCampo.minimo,
                            color: paleta.sobreAcentoContenedor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.xl),
                    Semantics(
                      liveRegion: true,
                      header: true,
                      child: Text(
                        l10n.proveedorAccesoRegistroEstaRevision,
                        style: texto.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.s),
                    Text(
                      l10n.proveedorAccesoAdministradorRevisaDron,
                      style: texto.bodyLarge?.copyWith(
                        color: paleta.textoSecundario,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        BarraAccionesCampo(
          principal: BotonPrincipalMarketplace(
            key: const Key('registro-operador-entrar-app'),
            texto: l10n.proveedorAccesoEntrarApp,
            alto: ObjetivoTactilCampo.guantes,
            onPressed: alTerminar,
          ),
        ),
      ],
    );
  }
}
