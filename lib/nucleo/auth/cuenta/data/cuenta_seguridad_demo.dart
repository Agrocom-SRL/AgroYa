import '../domain/cuenta_seguridad.dart';

/// En memoria, para el modo demo y las pruebas. Como el servidor en modo de
/// desarrollo, el código válido es siempre `000000`.
class CuentaSeguridadDemo implements CuentaSeguridadRepositorio {
  CuentaSeguridadDemo({
    this.telefonoVerificado = false,
    this.canalesCaidos = const {},
    this.metodosDeRecuperacionDemo = const [
      CanalCodigo.correo,
      CanalCodigo.whatsapp,
      CanalCodigo.sms,
    ],
    this.fallaMetodos,
    this.impedimentos = const [],
    DateTime Function()? ahora,
  }) : _ahora = ahora ?? DateTime.now;

  static const codigoValido = '000000';

  bool telefonoVerificado;

  /// Canales que responden `503 canal_no_disponible`.
  final Set<CanalCodigo> canalesCaidos;
  final List<ImpedimentoEliminacion> impedimentos;

  /// Lo que responde `GET /api/auth/recuperar/metodos` en el demo.
  final List<CanalCodigo> metodosDeRecuperacionDemo;

  /// Si no es `null`, leer los métodos de recuperación falla con ella.
  final CuentaFalla? fallaMetodos;
  final DateTime Function() _ahora;

  EliminacionCuenta? _eliminacion;
  String contrasena = 'demo';

  void _canal(CanalCodigo canal) {
    if (canalesCaidos.contains(canal)) throw CuentaCanalNoDisponible(canal);
  }

  void _codigo(String codigo) {
    if (codigo.trim() != codigoValido) throw const CuentaCodigoInvalido();
  }

  @override
  Future<List<CanalCodigo>> metodosDeRecuperacion() async {
    final falla = fallaMetodos;
    if (falla != null) throw falla;
    return metodosDeRecuperacionDemo;
  }

  @override
  Future<void> pedirRecuperacion({
    required String identificador,
    required AppCuenta app,
    required CanalCodigo canal,
  }) async => _canal(canal);

  @override
  Future<String> confirmarRecuperacion({
    required String identificador,
    required AppCuenta app,
    required String codigo,
    required String contrasenaNueva,
  }) async {
    _codigo(codigo);
    contrasena = contrasenaNueva;
    return 'demo.usuario';
  }

  @override
  Future<CodigoEnviado> pedirCodigoContrasena(CanalCodigo canal) async {
    _canal(canal);
    return const CodigoEnviado(destino: '+591 ••••• 45');
  }

  @override
  Future<void> cambiarContrasena({
    required String codigo,
    required String contrasenaNueva,
  }) async {
    _codigo(codigo);
    contrasena = contrasenaNueva;
  }

  @override
  Future<CodigoEnviado> pedirCodigoTelefono(CanalCodigo canal) async {
    if (telefonoVerificado) throw const CuentaTelefonoYaVerificado();
    _canal(canal);
    return const CodigoEnviado(destino: '+591 ••••• 45');
  }

  @override
  Future<void> confirmarTelefono(String codigo) async {
    _codigo(codigo);
    telefonoVerificado = true;
  }

  /// Consultas que faltan para que la verificación demo se dé por hecha:
  /// simula que la persona ya envió el mensaje por WhatsApp.
  int consultasHastaVerificar = 2;
  int _consultas = 0;

  /// Código de la última verificación demo iniciada.
  static const codigoVerificacionDemo = '482913';

  VerificacionIniciada _iniciadaDemo() {
    _consultas = 0;
    return VerificacionIniciada(
      verificacionId: '00000000-0000-4000-8000-000000000071',
      codigo: codigoVerificacionDemo,
      texto:
          'Verifico mi número en AgroYa. Mi código es $codigoVerificacionDemo',
      enlaceWhatsapp:
          'https://wa.me/59177316593?text=Verifico%20mi%20n%C3%BAmero%20en%20AgroYa.%20Mi%20c%C3%B3digo%20es%20$codigoVerificacionDemo',
      numeroEmpresa: '+59177316593',
      expiraEn: _ahora().add(const Duration(minutes: 10)),
    );
  }

  ConsultaVerificacion _consultaDemo({required bool conToken}) {
    _consultas++;
    if (_consultas < consultasHastaVerificar) {
      return const ConsultaVerificacion(EstadoVerificacion.pendiente);
    }
    return ConsultaVerificacion(
      EstadoVerificacion.verificada,
      token: conToken ? 'token-demo' : null,
    );
  }

  @override
  Future<VerificacionIniciada> iniciarVerificacionRegistro(
    String telefono,
  ) async => _iniciadaDemo();

  @override
  Future<ConsultaVerificacion> consultarVerificacionRegistro(String id) async =>
      _consultaDemo(conToken: true);

  @override
  Future<VerificacionIniciada> iniciarVerificacionCuenta() async {
    if (telefonoVerificado) throw const CuentaTelefonoYaVerificado();
    return _iniciadaDemo();
  }

  @override
  Future<ConsultaVerificacion> consultarVerificacionCuenta(String id) async {
    final c = _consultaDemo(conToken: false);
    if (c.estado == EstadoVerificacion.verificada) telefonoVerificado = true;
    return c;
  }

  @override
  Future<PerfilSeguridad> perfil() async =>
      PerfilSeguridad(telefonoVerificado: telefonoVerificado);

  @override
  Future<bool> renovarSiCorresponde({
    Duration margen = const Duration(days: 7),
  }) async => false;

  @override
  Future<ConsultaEliminacion> consultarEliminacion() async =>
      ConsultaEliminacion(
        eliminacion: _eliminacion,
        impedimentos: impedimentos,
      );

  @override
  Future<CodigoEnviado> pedirCodigoEliminacion(CanalCodigo canal) async {
    _canal(canal);
    return const CodigoEnviado(destino: '+591 ••••• 45');
  }

  @override
  Future<EliminacionCuenta> eliminarCuenta({
    String? contrasena,
    String? codigo,
  }) async {
    if (impedimentos.isNotEmpty) throw CuentaEliminacionBloqueada(impedimentos);
    if (codigo != null) {
      _codigo(codigo);
    } else if (contrasena != this.contrasena) {
      throw const CuentaContrasenaIncorrecta();
    }
    final ahora = _ahora();
    return _eliminacion = EliminacionCuenta(
      estado: EstadoEliminacion.solicitada,
      solicitadaEn: ahora,
      ejecutarDesde: ahora.add(const Duration(days: 7)),
    );
  }

  @override
  Future<EliminacionCuenta> conservarCuenta() async {
    final actual = _eliminacion;
    if (actual == null) throw const CuentaErrorDesconocido();
    _eliminacion = null;
    return EliminacionCuenta(
      estado: EstadoEliminacion.cancelada,
      solicitadaEn: actual.solicitadaEn,
      ejecutarDesde: actual.ejecutarDesde,
    );
  }
}
