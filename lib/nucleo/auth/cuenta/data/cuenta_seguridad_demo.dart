import '../domain/cuenta_seguridad.dart';

/// En memoria, para el modo demo y las pruebas. Como el servidor en modo de
/// desarrollo, el código válido es siempre `000000`.
class CuentaSeguridadDemo implements CuentaSeguridadRepositorio {
  CuentaSeguridadDemo({
    this.telefonoVerificado = false,
    this.telefono = '+59171234545',
    this.correo,
    this.correoVerificado = false,
    this.canalesCaidos = const {},
    List<PendienteEliminacion> pendientes = const [],
    this.trabajosEnCurso = 0,
    DateTime Function()? ahora,
  }) : pendientes = [...pendientes],
       _ahora = ahora ?? DateTime.now;

  static const codigoValido = '000000';

  bool telefonoVerificado;
  String? telefono;
  String? correo;
  bool correoVerificado;

  String? _correoPendiente;

  /// Canales que responden `503 canal_no_disponible`.
  final Set<CanalCodigo> canalesCaidos;
  final List<PendienteEliminacion> pendientes;

  /// Trabajos que daría de baja «Dar de baja todos mis trabajos».
  int trabajosEnCurso;

  final DateTime Function() _ahora;

  EliminacionCuenta? _eliminacion;

  void _canal(CanalCodigo canal) {
    if (canalesCaidos.contains(canal)) throw CuentaCanalNoDisponible(canal);
  }

  void _codigo(String codigo) {
    if (codigo.trim() != codigoValido) throw const CuentaCodigoInvalido();
  }

  /// Consultas que faltan para que la verificación demo se dé por hecha:
  /// simula que la persona ya confirmó el código.
  int consultasHastaVerificar = 2;

  /// Código de la última verificación demo iniciada.
  static const codigoVerificacionDemo = '482913';

  @override
  Future<CodigoEnviado> pedirCodigoCorreo(String correo) async {
    _canal(CanalCodigo.correo);
    if (correoVerificado && correo.trim() == this.correo) {
      throw const CuentaCorreoYaVerificado();
    }
    _correoPendiente = correo.trim();
    return CodigoEnviado(destino: correo.trim());
  }

  @override
  Future<void> confirmarCorreo({
    required String correo,
    required String codigo,
  }) async {
    _codigo(codigo);
    if (_correoPendiente != correo.trim()) {
      throw const CuentaCodigoInvalido();
    }
    this.correo = correo.trim();
    correoVerificado = true;
  }

  @override
  Future<PerfilSeguridad> perfil() async => PerfilSeguridad(
    telefonoVerificado: telefonoVerificado,
    telefono: telefono,
    correo: correo,
    correoVerificado: correoVerificado,
  );

  @override
  Future<bool> renovarSiCorresponde({
    Duration margen = const Duration(days: 7),
  }) async => false;

  @override
  Future<ConsultaEliminacion> consultarEliminacion() async =>
      ConsultaEliminacion(
        eliminacion: _eliminacion,
        pendientes: List.unmodifiable(pendientes),
      );

  @override
  Future<CodigoEnviado> pedirCodigoEliminacion(CanalCodigo canal) async {
    _canal(canal);
    return const CodigoEnviado(destino: 'a•••@correo.com');
  }

  @override
  Future<EliminacionCuenta> eliminarCuenta({required String codigo}) async {
    if (pendientes.isNotEmpty) {
      throw CuentaEliminacionBloqueada(List.unmodifiable(pendientes));
    }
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

  @override
  Future<VistaPreviaBaja> vistaPreviaBajaTrabajos() async => VistaPreviaBaja(
    trabajos: trabajosEnCurso,
    puntos: trabajosEnCurso,
    peso: trabajosEnCurso,
  );

  @override
  Future<List<int>> darDeBajaTrabajos({required String motivo}) async {
    if (motivo.trim().length < 10) {
      throw const CuentaDatosInvalidos(porCampo: {'motivo': 'min'});
    }
    final ids = [for (var i = 1; i <= trabajosEnCurso; i++) i];
    trabajosEnCurso = 0;
    pendientes.removeWhere(
      (p) => p.accion == AccionPendiente.darDeBajaTrabajos,
    );
    return ids;
  }
}
