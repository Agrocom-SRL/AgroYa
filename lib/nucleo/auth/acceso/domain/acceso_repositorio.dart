import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion;
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';

/// Lo que la puerta de acceso necesita saber de la sesión de cualquier app
/// (ADR 0060, fase 1b). Cada app tiene su tipo de sesión (`SesionCliente`,
/// `SesionProveedor`) con lo suyo, y lo implementa.
abstract interface class SesionDeAcceso {
  String get nombre;
  String get usuario;

  /// La cuenta está en los 7 días de gracia de su eliminación: la sesión es
  /// restringida (solo ve el estado, conserva la cuenta o cierra sesión).
  bool get enEliminacion;
}

/// Acceso de las dos apps (ADR 0060, fase 1b): primer uso, entrada y
/// registro con el contacto verificado, y cierre. Online-first (ADR 0009):
/// entrar y registrarse requieren red. [S] es la sesión de la app y [P] lo
/// que el servidor dice que sigue tras el registro. Las pantallas solo
/// conocen esta interfaz; cada app la nombra con su alias.
abstract interface class AccesoRepositorio<S extends SesionDeAcceso, P> {
  /// Sesión guardada en el dispositivo, o `null` si no hay nadie dentro.
  Future<S?> sesionActual();

  /// `true` cuando la persona ya recorrió la presentación inicial.
  Future<bool> onboardingVisto();

  Future<void> marcarOnboardingVisto();

  /// Crea la cuenta con el contacto ya verificado (sin usuario ni
  /// contraseña) y deja la sesión iniciada. Lanza una
  /// [RegistroConCelularFalla].
  Future<RegistroConCelularResultado<S, P>> registrarConCelular(
    DatosRegistroConCelular datos,
  );

  /// Entra a la cuenta existente del contacto ya verificado, sin usuario ni
  /// contraseña (ADR 0045, etapa 2). No lanza: devuelve la sesión abierta,
  /// [EntradaConCelularSinCuenta] (seguir al registro con el mismo [token])
  /// o [EntradaConCelularFallida] con su motivo.
  Future<EntradaConCelularResultado<S>> entrarConCelular(
    TokenDeVerificacion token,
  );

  /// Revoca el dispositivo, borra el token y descarta lo que el próximo
  /// usuario no debe ver.
  Future<void> cerrarSesion();
}
