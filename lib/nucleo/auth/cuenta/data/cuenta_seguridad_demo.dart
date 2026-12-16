import '../domain/cuenta_seguridad.dart';

/// En memoria, para el modo demo y las pruebas. Como el servidor en modo de
/// desarrollo, el código válido es siempre `000000`.
class CuentaSeguridadDemo implements CuentaSeguridadRepositorio {
  CuentaSeguridadDemo({
    this.telefonoVerificado = false,
    this.canalesCaidos = const {},
    this.impedimentos = const [],
    DateTime Function()? ahora,
  }) : _ahora = ahora ?? DateTime.now;

  static const codigoValido = '000000';

  bool telefonoVerificado;

  /// Canales que responden `503 canal_no_disponible`.
  final Set<CanalCodigo> canalesCaidos;
  final List<ImpedimentoEliminacion> impedimentos;

  final DateTime Function() _ahora;

  EliminacionCuenta? _eliminacion;

  void _canal(CanalCodigo canal) {
    if (canalesCaidos.contains(canal)) throw CuentaCanalNoDisponible(canal);
  }

  void _codigo(String codigo) {
    if (codigo.trim() != codigoValido) throw const CuentaCodigoInvalido();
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

  /// Código de la última verificación demo iniciada.
  static const codigoVerificacionDemo = '482913';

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
  Future<EliminacionCuenta> eliminarCuenta({required String codigo}) async {
    if (impedimentos.isNotEmpty) throw CuentaEliminacionBloqueada(impedimentos);
    _codigo(codigo);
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
