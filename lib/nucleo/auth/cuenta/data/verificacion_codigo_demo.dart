import '../domain/verificacion_codigo.dart';

/// En memoria, para el modo demo y las pruebas. Imita al servidor: el código
/// válido es `000000`, vence a los 10 minutos, el reenvío espera 30 segundos
/// y cada verificación admite 5 intentos.
class VerificacionCodigoDemo implements VerificacionCodigoRepositorio {
  VerificacionCodigoDemo({
    this.canalCaido = false,
    this.sinRed = false,
    DateTime Function()? ahora,
  }) : _ahora = ahora ?? DateTime.now;

  static const codigoValido = '000000';
  static const vigencia = Duration(minutes: 10);
  static const esperaReenvio = Duration(seconds: 30);
  static const intentosMaximos = 5;

  /// Simula `503 canal_no_disponible`.
  bool canalCaido;

  /// Simula la ausencia de red.
  bool sinRed;

  final DateTime Function() _ahora;
  final Map<String, _Estado> _verificaciones = {};
  int _secuencia = 0;

  void _red() {
    if (sinRed) throw const VerificacionSinConexion();
  }

  VerificacionIniciada _emitir(String id) {
    final ahora = _ahora();
    final estado = _Estado(
      expiraEn: ahora.add(vigencia),
      reenviarEn: ahora.add(esperaReenvio),
    );
    _verificaciones[id] = estado;
    return VerificacionIniciada(
      verificacionId: id,
      expiraEn: estado.expiraEn,
      reenviarEn: estado.reenviarEn,
    );
  }

  @override
  Future<VerificacionIniciada> iniciar({
    required String telefono,
    required AppCuenta app,
  }) async {
    _red();
    if (canalCaido) throw const VerificacionCanalNoDisponible();
    return _emitir('demo-${++_secuencia}');
  }

  @override
  Future<VerificacionIniciada> reenviar({
    required String verificacionId,
    required String telefono,
    required AppCuenta app,
  }) async {
    _red();
    if (canalCaido) throw const VerificacionCanalNoDisponible();
    final previo = _verificaciones[verificacionId];
    if (previo == null) throw const VerificacionCodigoInvalido();
    final falta = previo.reenviarEn.difference(_ahora());
    if (falta > Duration.zero) throw VerificacionDemasiadosIntentos(falta);
    return _emitir(verificacionId);
  }

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) async {
    _red();
    final estado = _verificaciones[verificacionId];
    if (estado == null) throw const VerificacionCodigoInvalido();
    if (estado.intentos >= intentosMaximos) {
      throw const VerificacionDemasiadosIntentos(esperaReenvio);
    }
    if (!_ahora().isBefore(estado.expiraEn)) {
      throw const VerificacionCodigoInvalido();
    }
    estado.intentos++;
    if (codigo.trim() != codigoValido) throw const VerificacionCodigoInvalido();
    _verificaciones.remove(verificacionId);
    return TokenDeVerificacion('demo-token-$verificacionId');
  }
}

class _Estado {
  _Estado({required this.expiraEn, required this.reenviarEn});

  final DateTime expiraEn;
  final DateTime reenviarEn;
  int intentos = 0;
}
