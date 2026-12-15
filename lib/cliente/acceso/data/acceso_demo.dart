import '../../../nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import '../../../nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion;
import '../../../nucleo/legal/data/legal_demo.dart';
import '../../../nucleo/legal/domain/legal.dart';
import '../../../nucleo/marketplace/demo/datos_demo.dart';
import '../../demo/almacen_demo_cliente.dart';
import '../domain/acceso_repositorio.dart';

/// Acceso en memoria del modo demo (ADR 0010). No hay cuentas reales:
/// cualquier usuario entra con una contraseña de 4 caracteres o
/// más. Tres valores fijos permiten ver los estados de error:
///
/// - usuario [usuarioSinConexion]: responde como si no hubiera red;
/// - contraseña [contrasenaIncorrecta]: credenciales inválidas;
/// - registro con [usuarioOcupado]: error de validación junto al campo;
/// - registro con [usuarioYaRegistrado]: `409 cuenta_ya_registrada`;
/// - registro con [usuarioTerminosViejos]: `422 version_legal_desactualizada`
///   mientras no acepte los términos nuevos de
///   [LegalDemo.vigentesNuevasDemo].
///
/// El registro no necesita red: las versiones legales salen de [LegalDemo].
class AccesoDemo implements AccesoRepositorio {
  AccesoDemo(
    this._almacen, {
    this.latencia = const Duration(milliseconds: 700),
    bool onboardingVisto = false,
    bool sesionIniciada = false,
  }) : _onboardingVisto = onboardingVisto {
    if (sesionIniciada) _almacen.sesion = sesionBase;
  }

  static const usuarioSinConexion = 'sinred';
  static const usuarioOcupado = 'ocupado';

  /// Token de verificación del celular que el demo rechaza como vencido.
  static const tokenVencido = 'token-vencido';
  static const usuarioYaRegistrado = 'yaregistrado';
  static const usuarioTerminosViejos = 'terminosviejos';

  /// Token de verificación que el demo rechaza como `token_de_verificacion_invalido`.
  static const tokenInvalidoDemo = 'token-invalido';

  /// Token de verificación que el demo trata como un celular que ya tiene
  /// cuenta (`409 cuenta_ya_registrada`). Cualquier otro token crea la cuenta.
  static const tokenCuentaExistenteDemo = 'token-ya-registrado';
  static const contrasenaIncorrecta = 'incorrecta';

  /// Token de verificación de un celular sin cuenta: entrar con él devuelve
  /// `404 sin_cuenta`. [tokenInvalidoDemo] devuelve token inválido y
  /// cualquier otro entra a la cuenta de [sesionBase].
  static const tokenSinCuentaDemo = 'token-sin-cuenta';

  /// El cliente ficticio de los datos demo.
  static const sesionBase = SesionCliente(
    nombre: DatosDemo.clienteNombre,
    empresa: DatosDemo.clienteEmpresa,
    usuario: 'hugo.antelo',
    telefono: '+591 7712 3456',
  );

  final AlmacenDemoCliente _almacen;
  final Duration latencia;
  bool _onboardingVisto;

  @override
  Future<SesionCliente?> sesionActual() async => _almacen.sesion;

  @override
  Future<bool> onboardingVisto() async => _onboardingVisto;

  @override
  Future<void> marcarOnboardingVisto() async => _onboardingVisto = true;

  @override
  Future<SesionCliente> iniciarSesion({
    required String usuario,
    required String contrasena,
  }) async {
    await Future<void>.delayed(latencia);
    final c = usuario.trim().toLowerCase();
    if (c == usuarioSinConexion) {
      throw const AccesoExcepcion(MotivoFalloAcceso.sinConexion);
    }
    if (contrasena == contrasenaIncorrecta || contrasena.length < 4) {
      throw const AccesoExcepcion(MotivoFalloAcceso.credencialesInvalidas);
    }
    final sesion = SesionCliente(
      nombre: sesionBase.nombre,
      empresa: sesionBase.empresa,
      usuario: c,
      telefono: sesionBase.telefono,
    );
    _almacen.sesion = sesion;
    return sesion;
  }

  @override
  Future<SesionCliente> registrar(DatosRegistroCliente datos) async {
    await Future<void>.delayed(latencia);
    final c = datos.usuario.trim().toLowerCase();
    if (c == usuarioSinConexion) {
      throw const AccesoExcepcion(MotivoFalloAcceso.sinConexion);
    }
    if (c == usuarioYaRegistrado) {
      throw const AccesoExcepcion(
        MotivoFalloAcceso.cuentaYaRegistrada,
        tipoCuenta: 'cliente',
      );
    }
    if (datos.tokenDeVerificacion == tokenVencido) {
      throw const AccesoExcepcion(MotivoFalloAcceso.verificacionDeTelefono);
    }
    final nuevos = LegalDemo.vigentesNuevasDemo.terminos.version;
    if (c == usuarioTerminosViejos &&
        datos.aceptacion.terminosVersion != nuevos) {
      throw const VersionLegalDesactualizada(LegalDemo.vigentesNuevasDemo);
    }
    if (c == usuarioOcupado) {
      throw const AccesoExcepcion(
        MotivoFalloAcceso.validacion,
        porCampo: {CampoAcceso.usuario: 'Ese usuario ya existe. Elige otro'},
      );
    }
    final sesion = SesionCliente(
      nombre: datos.nombre.trim(),
      usuario: c,
      telefono: datos.telefono.trim(),
    );
    _almacen.sesion = sesion;
    return sesion;
  }

  @override
  Future<RegistroConCelularResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    await Future<void>.delayed(latencia);
    switch (datos.token.valor) {
      case tokenInvalidoDemo:
        throw const RegistroTokenInvalido();
      case tokenCuentaExistenteDemo:
        throw const RegistroCuentaYaRegistrada();
    }
    final sesion = SesionCliente(
      nombre: '${datos.nombre.trim()} ${datos.apellido.trim()}',
      usuario: '',
      telefono: sesionBase.telefono,
    );
    _almacen.sesion = sesion;
    return RegistroConCelularResultado(
      sesion: sesion,
      falta: const [
        PasoPendienteRegistro.documento,
        PasoPendienteRegistro.correo,
      ],
    );
  }

  @override
  Future<EntradaConCelularResultado<SesionCliente>> entrarConCelular(
    TokenDeVerificacion token,
  ) async {
    await Future<void>.delayed(latencia);
    switch (token.valor) {
      case tokenSinCuentaDemo:
        return const EntradaConCelularSinCuenta();
      case tokenInvalidoDemo:
        return const EntradaConCelularFallida(
          MotivoFallaEntradaConCelular.tokenInvalido,
        );
    }
    _almacen.sesion = sesionBase;
    return const EntradaConCelularAbierta(sesion: sesionBase, falta: []);
  }

  @override
  Future<void> cerrarSesion() async => _almacen.sesion = null;
}
