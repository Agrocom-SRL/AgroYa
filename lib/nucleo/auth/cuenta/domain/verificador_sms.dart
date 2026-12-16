/// El SMS del código cuando el servidor responde `modo: firebase` (ADR 0050):
/// lo envía Firebase Phone Auth desde la app y la prueba que queda (el ID
/// token de Firebase) se canjea en la API por el token de verificación.
///
/// La interfaz existe para inyectar un doble en las pruebas y el modo de
/// desarrollo de simuladores; la implementación real vive en `data/`.
/// Todas las operaciones lanzan una `VerificacionCodigoFalla`.
library;

/// Firebase envió el SMS.
class EnvioSms {
  const EnvioSms({
    required this.id,
    this.codigoAutomatico,
    this.idTokenAutomatico,
  });

  /// Id de la verificación de Firebase; se usa al confirmar el código.
  final String id;

  /// Android: el código que Play Services leyó del SMS sin permisos
  /// (autorrecuperación). Emite a lo más una vez; `null` si no aplica.
  final Stream<String>? codigoAutomatico;

  /// Android, verificación instantánea: Play Services verificó el celular sin
  /// SMS ni código y Firebase ya entregó el ID token. Emite a lo más una vez
  /// (o una `VerificacionCodigoFalla`); `null` si no aplica.
  final Stream<String>? idTokenAutomatico;
}

abstract interface class VerificadorSms {
  /// Envía el SMS a [telefono] (E.164). Un segundo envío al mismo número
  /// reusa el `forceResendingToken` de Firebase.
  Future<EnvioSms> enviar(String telefono);

  /// Confirma [codigo] con Firebase, devuelve el ID token y cierra la sesión
  /// de Firebase (solo sirve para verificar el celular).
  Future<String> idToken({required String id, required String codigo});
}
