/// Entrar a una cuenta existente con el celular ya verificado, sin usuario ni
/// contraseña (ADR 0045, etapa 2): `POST /api/sesion/por-celular`. Lo usan
/// las dos apps; [S] es la sesión de cada una. Son tipos, no mensajes: la
/// interfaz pone el texto.
sealed class EntradaConCelularResultado<S> {
  const EntradaConCelularResultado();
}

/// `200`: la sesión quedó abierta y el token guardado. [falta] es lo que la
/// persona completa con la sesión abierta (hoy solo `correo`), tal como lo
/// manda el servidor.
final class EntradaConCelularAbierta<S> extends EntradaConCelularResultado<S> {
  const EntradaConCelularAbierta({required this.sesion, required this.falta});

  final S sesion;
  final List<String> falta;
}

/// `404 sin_cuenta`: el número no tiene cuenta de esta app. El token de
/// verificación NO se gastó: la app sigue al registro con el mismo token.
final class EntradaConCelularSinCuenta<S>
    extends EntradaConCelularResultado<S> {
  const EntradaConCelularSinCuenta();
}

/// No se abrió la sesión; [motivo] dice por qué.
final class EntradaConCelularFallida<S> extends EntradaConCelularResultado<S> {
  const EntradaConCelularFallida(this.motivo, {this.esperaSegundos});

  final MotivoFallaEntradaConCelular motivo;

  /// `Retry-After` de un `429`, en segundos.
  final int? esperaSegundos;
}

enum MotivoFallaEntradaConCelular {
  /// `422 token_de_verificacion_invalido`: vencido, usado o de otra app; hay
  /// que verificar el celular de nuevo.
  tokenInvalido,

  /// `403 cuenta_deshabilitada`.
  cuentaDeshabilitada,

  /// `409 telefono_en_conflicto`: el número está en una cuenta sin verificar
  /// o en más de una; lo resuelve soporte.
  telefonoEnConflicto,

  /// `409 rol_dispositivo_requerido` sin ningún rol de esta app, o la sesión
  /// abierta es de un rol que esta app no maneja.
  cuentaAjena,

  /// `429`: demasiados intentos; ver `esperaSegundos`.
  demasiadosIntentos,

  /// `503 canal_no_disponible`: el acceso por celular está apagado.
  noDisponible,

  /// Sin red o el servidor no respondió.
  sinConexion,

  /// Cualquier otra respuesta inesperada.
  desconocido,
}

/// El motivo de una respuesta de error de `POST /api/sesion/por-celular`
/// según su código HTTP y el `codigo` del cuerpo. No cubre `404 sin_cuenta`
/// ni `409 rol_dispositivo_requerido`, que cada app resuelve antes.
MotivoFallaEntradaConCelular motivoDeEntradaConCelular(
  int estado,
  Object? codigo,
) => switch ((estado, codigo)) {
  (422, 'token_de_verificacion_invalido') =>
    MotivoFallaEntradaConCelular.tokenInvalido,
  (403, 'cuenta_deshabilitada') =>
    MotivoFallaEntradaConCelular.cuentaDeshabilitada,
  (409, 'telefono_en_conflicto') =>
    MotivoFallaEntradaConCelular.telefonoEnConflicto,
  (409, 'rol_dispositivo_requerido') =>
    MotivoFallaEntradaConCelular.cuentaAjena,
  (429, _) => MotivoFallaEntradaConCelular.demasiadosIntentos,
  (503, 'canal_no_disponible') => MotivoFallaEntradaConCelular.noDisponible,
  _ => MotivoFallaEntradaConCelular.desconocido,
};
