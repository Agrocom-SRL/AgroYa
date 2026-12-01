import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../auth/cuenta/domain/cuenta_seguridad.dart';
import '../../../../auth/cuenta/presentation/cuenta_ya_registrada_pantalla.dart';
import '../../../../auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import '../../../../auth/cuenta/presentation/verificar_telefono_hoja.dart';
import '../../../../camara/selector_imagen.dart';
import '../../../../legal/domain/legal.dart';
import '../../../../legal/presentation/bloque_legal_registro.dart';
import '../../../../legal/presentation/legal_cubit.dart';
import '../../../../ui/componentes/barra_acciones_campo.dart';
import '../../../../ui/componentes/boton_secundario_campo.dart';
import '../../../../ui/componentes/capa_enviando_campo.dart';
import '../../../../ui/componentes/encabezado_de_marca.dart';
import 'lienzo_acceso_piloto.dart';
import '../../../../ui/componentes/indicador_pasos_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tipografia_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../ui/boton_principal_marketplace.dart';
import '../../../ui/campo_formulario_marketplace.dart';
import '../../../ui/marketplace_ui.dart';
import '../domain/acceso_proveedor.dart';
import 'acceso_cubit.dart';
import 'registro_cubit.dart';
import '../../../../permisos/permiso_app.dart';
import '../../../../permisos/presentation/asegurar_permiso.dart';

/// Abre el alta del piloto independiente sobre el ingreso. Al terminar, la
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

/// El alta del piloto independiente en cuatro pasos: sus datos (con el
/// correo de respaldo), su licencia, su dron y las fotos del dron; antes de
/// «Crear cuenta», en el último paso, la mayoría de edad y la aceptación de
/// los términos y la privacidad vigentes, que se cargan al abrir el registro
/// (`GET /api/legal/vigentes`). Un administrador lo aprueba antes de que
/// pueda ver solicitudes.
///
/// Con el lenguaje de «Publicar solicitud» del cliente: cabecera con la
/// flecha del paso anterior a la izquierda, el título y «N de 4», y la ✕ que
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
    l10n.proveedorAccesoLicencia,
    l10n.proveedorAccesoEquipo,
    l10n.proveedorAccesoFotosDelDron,
  ];
  List<String> _apoyos(BuildContext context) => [
    l10n.proveedorAccesoAsiIdentificamosContactanLos,
    l10n.proveedorAccesoAdministradorRevisaAntesQue,
    l10n.proveedorAccesoDronVehiculoRevisamosAntes,
    l10n.proveedorAccesoFrontalLateralPlacaSerie,
  ];
  List<String> get _etiquetasPasos => [
    l10n.proveedorRegistroPasoDatos,
    l10n.proveedorRegistroPasoLicencia,
    l10n.proveedorRegistroPasoDron,
    l10n.proveedorRegistroPasoFotos,
  ];
  final _claves = List.generate(3, (_) => GlobalKey<FormState>());
  int _paso = 0;
  int _pasoMostrado = 0;
  final _lista = ScrollController();

  final _nombres = TextEditingController();
  final _apellidos = TextEditingController();
  final _documento = TextEditingController();
  final _nacimiento = TextEditingController();
  final _telefono = TextEditingController();
  final _usuario = TextEditingController();
  final _contrasena = TextEditingController();
  final _licencia = TextEditingController();
  final _licenciaVence = TextEditingController();
  final _categoria = TextEditingController();
  final _marca = TextEditingController();
  final _modelo = TextEditingController();
  final _serie = TextEditingController();
  final _anio = TextEditingController();
  final _capacidad = TextEditingController();
  final _pasada = TextEditingController();
  final _correo = TextEditingController();

  DateTime? _fechaNacimiento;
  DateTime? _fechaVence;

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
      _telefono,
      _usuario,
      _contrasena,
      _licencia,
      _licenciaVence,
      _categoria,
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

  void _siguiente() {
    if (_paso < 3 && !(_claves[_paso].currentState?.validate() ?? false)) {
      return;
    }
    if (_paso == 0 && _fechaNacimiento == null) {
      setState(() {});
      return;
    }
    if (_paso < 3) {
      setState(() => _paso++);
      return;
    }
    // Crear la cuenta exige las dos casillas y las versiones vigentes; si
    // la cuenta ya se creó y se reintenta un paso posterior, ya no.
    final creaCuenta =
        context.read<RegistroCubit>().state.paso == PasoRegistro.cuenta;
    if (creaCuenta &&
        (_legal.state.vigentes == null || !_mayorDeEdad || !_aceptaLegal)) {
      setState(() => _intentoCrear = true);
      return;
    }
    _enviar();
  }

  void _enviar() {
    final persona = DatosPersona(
      nombres: _nombres.text,
      apellidos: _apellidos.text,
      documentoIdentidad: _documento.text,
      fechaNacimiento: _fechaNacimiento!,
      telefono: _telefono.text,
      usuario: _usuario.text,
      contrasena: _contrasena.text,
      licenciaNumero: _licencia.text.trim().isEmpty ? null : _licencia.text,
      licenciaVence: _fechaVence,
      categoriaHabilitacion: _categoria.text.trim().isEmpty
          ? null
          : _categoria.text,
      correo: _correo.text.trim(),
      aceptacion: AceptacionLegal(
        terminosVersion: _legal.state.vigentes?.terminos.version ?? '',
        privacidadVersion: _legal.state.vigentes?.privacidad.version ?? '',
      ),
    );
    final dron = DatosDron(
      marca: _marca.text,
      modelo: _modelo.text,
      numeroSerie: _serie.text,
      anio: int.tryParse(_anio.text.trim()),
      capacidadTanqueL: Decimal.parse(
        _capacidad.text.trim().replaceAll(',', '.'),
      ),
      anchoPasadaM: Decimal.parse(_pasada.text.trim().replaceAll(',', '.')),
    );
    context.read<RegistroCubit>().enviar(persona, dron);
  }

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
  }) => Padding(
    padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
    child: CampoFormularioMarketplace(
      etiqueta: etiqueta,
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
            controller: c,
            validator: (_) => obligatoria && valor == null
                ? l10n.proveedorAccesoEligeUnaFecha
                : null,
          ),
        ),
      ),
    ),
  );

  /// El primer paso con un campo que el servidor rechazó.
  int _pasoDeErrores(Map<String, String> errores) {
    const persona = {
      'nombres',
      'apellidos',
      'documento_identidad',
      'fecha_nacimiento',
      'telefono',
      'username',
      'password',
      'nombre',
      'email',
    };
    const legal = {
      'mayor_de_edad',
      'acepta_terminos_version',
      'acepta_privacidad_version',
    };
    const licencia = {
      'licencia_numero',
      'licencia_vence',
      'categoria_habilitacion',
    };
    if (errores.keys.any(persona.contains)) return 0;
    if (errores.keys.any(licencia.contains)) return 1;
    if (errores.keys.any(legal.contains)) return 3;
    return 2;
  }

  Widget _pasoPersona(Map<String, String> errores) => Form(
    key: _claves[0],
    child: Column(
      children: [
        _campo(l10n.proveedorAccesoNombres, _nombres),
        _campo(l10n.proveedorAccesoApellidos, _apellidos),
        _campo(
          l10n.proveedorAccesoCarnetIdentidad,
          _documento,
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
        ),
        _campo(
          l10n.proveedorAccesoTelefono,
          _telefono,
          teclado: TextInputType.phone,
          errorServidor: errores['telefono'],
        ),
        _campo(
          l10n.proveedorAccesoUsuario,
          _usuario,
          errorServidor: errores['username'],
          mayusculas: TextCapitalization.none,
          ayuda: l10n.proveedorAccesoConEsteUsuarioEntras,
        ),
        _campo(
          l10n.proveedorAccesoContrasena,
          _contrasena,
          oculto: true,
          errorServidor: errores['password'],
          mayusculas: TextCapitalization.none,
          ayuda: l10n.cuentaContrasenaMinimo(ReglasContrasena.largoMinimo),
          validator: ReglasContrasena.validarNueva,
        ),
        _campo(
          l10n.registroCorreoEtiqueta,
          _correo,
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

  /// La licencia es opcional (en Bolivia no se exige): se valida solo si la
  /// persona llena alguno de sus tres datos, y entonces se piden los tres.
  bool get _licenciaEmpezada =>
      _licencia.text.trim().isNotEmpty ||
      _categoria.text.trim().isNotEmpty ||
      _fechaVence != null;

  String? _licenciaCompleta(String? v) =>
      _licenciaEmpezada && (v ?? '').trim().isEmpty
      ? l10n.proveedorAccesoDatoObligatorio
      : null;

  Widget _pasoLicencia(Map<String, String> errores) => Form(
    key: _claves[1],
    child: Column(
      children: [
        _campo(
          l10n.proveedorAccesoNumeroLicenciaPiloto,
          _licencia,
          validator: _licenciaCompleta,
          errorServidor: errores['licencia_numero'],
          mayusculas: TextCapitalization.characters,
        ),
        _fecha(
          l10n.proveedorAccesoVence,
          _licenciaVence,
          _fechaVence,
          () async {
            final f = await _elegirFecha(
              inicial: DateTime.now().add(const Duration(days: 365)),
              primera: DateTime.now(),
              ultima: DateTime.now().add(const Duration(days: 365 * 10)),
            );
            if (f != null) {
              setState(() {
                _fechaVence = f;
                _licenciaVence.text = _texto(f);
              });
            }
          },
          obligatoria: _licenciaEmpezada,
        ),
        _campo(
          l10n.proveedorAccesoCategoriaHabilitacion,
          _categoria,
          validator: _licenciaCompleta,
          errorServidor: errores['categoria_habilitacion'],
          ayuda: l10n.proveedorAccesoComoFiguraLicencia,
          mayusculas: TextCapitalization.characters,
        ),
      ],
    ),
  );

  Widget _pasoDron(Map<String, String> errores) => Form(
    key: _claves[2],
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
        _campo(l10n.proveedorAccesoMarca, _marca),
        _campo(l10n.proveedorAccesoModelo, _modelo),
        _campo(
          l10n.proveedorAccesoNumeroSerie,
          _serie,
          errorServidor: errores['numero_serie'],
          mayusculas: TextCapitalization.characters,
        ),
        _campo(
          l10n.proveedorAccesoAnoOpcional,
          _anio,
          teclado: TextInputType.number,
          validator: (_) => null,
        ),
        _campo(
          l10n.proveedorAccesoCapacidadDelTanqueLitros,
          _capacidad,
          validator: _decimal,
          teclado: const TextInputType.numberWithOptions(decimal: true),
        ),
        _campo(
          l10n.proveedorAccesoAnchoPasadaMetros,
          _pasada,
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
            setState(() {
              _aceptaLegal = false;
              _paso = 3;
            });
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
      // Un error por campo devuelve al paso donde está el campo.
      listenWhen: (a, b) =>
          b.erroresPorCampo.isNotEmpty &&
          a.erroresPorCampo != b.erroresPorCampo,
      listener: (context, e) =>
          setState(() => _paso = _pasoDeErrores(e.erroresPorCampo)),
      builder: (context, estado) {
        final errores = estado.erroresPorCampo;
        final paleta = context.paleta;
        final margen = EspaciadoCampo.margenLateral(
          MediaQuery.sizeOf(context).width,
        );
        if (_pasoMostrado != _paso) {
          // Cada paso empieza arriba: la lista no arrastra el desplazamiento
          // del paso anterior.
          _pasoMostrado = _paso;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_lista.hasClients) _lista.jumpTo(0);
          });
        }
        final faltanFotos = _paso == 3 && !estado.fotosObligatoriasListas;
        if (estado.terminado) {
          return Scaffold(body: _Listo(alTerminar: widget.alTerminar));
        }
        return PantallaEnviandoCampo(
          key: const Key('registro-piloto-enviando'),
          enviando: estado.enviando,
          mensaje: l10n.envioCreandoCuenta,
          child: PopScope(
            // El gesto de volver retrocede un paso; en el primero cierra.
            canPop: _paso == 0 && !estado.enviando,
            onPopInvokedWithResult: (salio, _) {
              if (!salio && _paso > 0 && !estado.enviando) {
                setState(() => _paso--);
              }
            },
            child: LienzoAccesoPiloto(
              desplazable: false,
              encabezado: const EncabezadoDeMarca(
                rol: RolApp.piloto,
                compacto: true,
                sobreFoto: true,
              ),
              child: SafeArea(
                top: false,
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: EspaciadoCampo.m),
                    _Cabecera(
                      paso: _paso,
                      etiquetas: _etiquetasPasos,
                      enviando: estado.enviando,
                      alRetroceder: () => setState(() => _paso--),
                      alCerrar: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: ListView(
                        key: const Key('registro-piloto-lista'),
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
                              _paso + 1,
                              _titulos(context).length,
                              _titulos(context)[_paso],
                            ),
                            excludeSemantics: true,
                            child: Text(
                              _titulos(context)[_paso],
                              style: texto.headlineMedium,
                            ),
                          ),
                          const SizedBox(height: EspaciadoCampo.s),
                          Text(
                            _apoyos(context)[_paso],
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
                          switch (_paso) {
                            0 => _pasoPersona(errores),
                            1 => _pasoLicencia(errores),
                            2 => _pasoDron(errores),
                            _ => _PasoFotos(estado: estado),
                          },
                          if (_paso == 3 && estado.paso == PasoRegistro.cuenta)
                            _bloqueLegal(estado),
                        ],
                      ),
                    ),
                    BarraAccionesCampo(
                      nota: faltanFotos
                          ? Text(
                              l10n.proveedorAccesoFaltanLasFotosObligatorias,
                              style: texto.bodyMedium?.copyWith(
                                color: paleta.textoSecundario,
                              ),
                            )
                          : null,
                      principal: BotonPrincipalMarketplace(
                        key: const Key('registro-piloto-continuar'),
                        texto: _paso < 3
                            ? l10n.proveedorAccesoContinuar
                            : estado.paso == PasoRegistro.cuenta
                            ? l10n.proveedorAccesoCrearCuenta
                            : l10n.proveedorAccesoReintentar,
                        alto: ObjetivoTactilCampo.guantes,
                        enviando: estado.enviando,
                        textoEnviando: l10n.envioCreandoCuenta,
                        onPressed: faltanFotos ? null : _siguiente,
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
/// título «Registro de piloto» con «N de 4» en mono y la ✕ que cierra el
/// registro a la derecha; debajo, el indicador de pasos. Con el texto muy
/// grande el título baja a su propia línea y el indicador queda en barras.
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
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    const tamano = BoxConstraints.tightFor(
      width: ObjetivoTactilCampo.guantes,
      height: ObjetivoTactilCampo.guantes,
    );
    final atras = paso == 0
        ? null
        : IconButton(
            key: const Key('registro-piloto-atras'),
            tooltip: l10n.proveedorAccesoPasoAnterior,
            constraints: tamano,
            onPressed: enviando ? null : alRetroceder,
            icon: const Icon(Icons.arrow_back_rounded),
          );
    final cerrar = IconButton(
      key: const Key('registro-piloto-cerrar'),
      tooltip: l10n.proveedorRegistroCerrar,
      constraints: tamano,
      onPressed: enviando ? null : alCerrar,
      icon: const Icon(Icons.close_rounded),
    );
    final titulo = Semantics(
      header: true,
      child: Text(
        l10n.proveedorAccesoRegistroPiloto,
        style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
      ),
    );
    final cuenta = l10n.proveedorRegistroPasoDe(paso + 1, etiquetas.length);
    final pasoDe = ExcludeSemantics(
      child: Text(
        ampliado ? '$cuenta · ${etiquetas[paso]}' : cuenta,
        style: TipografiaCampo.cifraSecundaria.copyWith(
          color: paleta.textoSecundario,
        ),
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
                atras ?? SizedBox(width: margen - EspaciadoCampo.xs),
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

  /// La sesión ya está abierta tras el alta: se ofrece verificar el teléfono
  /// con un código (opcional; también está en Seguridad del perfil).
  static bool _puedeVerificarTelefono(BuildContext context) {
    try {
      context.read<CuentaSeguridadRepositorio>();
      return true;
    } on ProviderNotFoundException {
      return false;
    }
  }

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
                      l10n.proveedorAccesoAdministradorRevisaLicenciaDron,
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
          secundaria: _puedeVerificarTelefono(context)
              ? TextButton.icon(
                  key: const Key('registro-verificar-telefono'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      ObjetivoTactilCampo.guantes,
                    ),
                    foregroundColor: paleta.acentoTexto,
                  ),
                  onPressed: () => mostrarVerificarTelefono(context),
                  icon: const Icon(Icons.phone_android_rounded),
                  label: Text(l10n.cuentaVerificarMiTelefono),
                )
              : null,
          principal: BotonPrincipalMarketplace(
            key: const Key('registro-piloto-entrar-app'),
            texto: l10n.proveedorAccesoEntrarApp,
            alto: ObjetivoTactilCampo.guantes,
            onPressed: alTerminar,
          ),
        ),
      ],
    );
  }
}
