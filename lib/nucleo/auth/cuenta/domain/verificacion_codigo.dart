/// Verificación del celular por código de 6 dígitos (ADR 0045). El servidor
/// envía el código por el canal que elige y decide formato, vencimiento, espera del
/// reenvío e intentos; la app muestra lo que entrega y envía la respuesta.
/// El código nunca se guarda en disco, preferencias ni logs.
library;

import 'cuenta_seguridad.dart' show AppCuenta;

export 'cuenta_seguridad.dart' show AppCuenta;

/// `true` si el destino del código es un correo y no un celular (ADR 0049).
/// Solo distingue la forma: la validez la decide el servidor.
bool esCorreoDestino(String destino) => destino.contains('@');

/// El servidor envió el código. Las fechas las fija el servidor.
class VerificacionIniciada {
  const VerificacionIniciada({
    required this.verificacionId,
    required this.expiraEn,
    required this.reenviarEn,
    this.codigoAutomatico,
    this.verificadoAutomatico,
  });

  final String verificacionId;

  /// Cuándo vence el código; `null` si lo envió Firebase, que no lo informa.
  final DateTime? expiraEn;

  /// Desde cuándo se puede pedir otro código.
  final DateTime reenviarEn;

  /// Android con Firebase: el código que Play Services leyó del SMS. La
  /// pantalla lo pone en la casilla y sigue sola (ADR 0050).
  final Stream<String>? codigoAutomatico;

  /// Android con Firebase, verificación instantánea: el celular quedó
  /// verificado sin código y la pantalla pasa a verificado sola (ADR 0050).
  /// Emite a lo más una vez, o una [VerificacionCodigoFalla].
  final Stream<TokenDeVerificacion>? verificadoAutomatico;
}

/// Prueba opaca de que el celular quedó verificado; se entrega al crear la
/// cuenta. No se interpreta ni se imprime.
class TokenDeVerificacion {
  const TokenDeVerificacion(this.valor);

  final String valor;

  @override
  bool operator ==(Object other) =>
      other is TokenDeVerificacion && other.valor == valor;

  @override
  int get hashCode => valor.hashCode;

  @override
  String toString() => 'TokenDeVerificacion(•••)';
}

/// Por qué falló una operación de verificación del celular.
sealed class VerificacionCodigoFalla implements Exception {
  const VerificacionCodigoFalla();
}

/// Sin red o el servidor no respondió.
final class VerificacionSinConexion extends VerificacionCodigoFalla {
  const VerificacionSinConexion();
}

/// Código inválido, vencido o gastado: el servidor no los distingue.
final class VerificacionCodigoInvalido extends VerificacionCodigoFalla {
  const VerificacionCodigoInvalido();
}

/// `429`: hay que esperar [espera] (`Retry-After`) antes de reintentar.
final class VerificacionDemasiadosIntentos extends VerificacionCodigoFalla {
  const VerificacionDemasiadosIntentos(this.espera);

  final Duration espera;
}

/// `503`: el canal de envío no está disponible.
final class VerificacionCanalNoDisponible extends VerificacionCodigoFalla {
  const VerificacionCanalNoDisponible();
}

/// Error inesperado.
final class VerificacionErrorDesconocido extends VerificacionCodigoFalla {
  const VerificacionErrorDesconocido();
}

/// Contrato de la verificación del celular. Todas lanzan una
/// [VerificacionCodigoFalla].
///
/// `telefono` es el destino del código: un celular normalizado o un correo
/// (ver [esCorreoDestino]); el servidor envía por SMS o por correo.
abstract interface class VerificacionCodigoRepositorio {
  Future<VerificacionIniciada> iniciar({
    required String telefono,
    required AppCuenta app,
  });

  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  });

  /// Mismo resultado que [iniciar].
  Future<VerificacionIniciada> reenviar({
    required String verificacionId,
    required String telefono,
    required AppCuenta app,
  });
}
