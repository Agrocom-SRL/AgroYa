import '../../../nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion;
import '../../../nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import '../../../nucleo/legal/domain/legal.dart';

/// Sesión del cliente: lo mínimo que la interfaz necesita para saludar y
/// para saber que hay alguien dentro. El token nunca sale del repositorio.
class SesionCliente {
  const SesionCliente({
    required this.nombre,
    required this.usuario,
    this.empresa,
    this.telefono,
    this.enEliminacion = false,
  });

  final String nombre;
  final String usuario;
  final String? empresa;
  final String? telefono;

  /// La cuenta está en los 7 días de gracia de su eliminación: la sesión es
  /// restringida (solo ve el estado, conserva la cuenta o cierra sesión).
  final bool enEliminacion;

  /// Primer nombre, para el saludo.
  String get primerNombre => nombre.trim().split(RegExp(r'\s+')).first;

  @override
  bool operator ==(Object other) =>
      other is SesionCliente &&
      other.nombre == nombre &&
      other.usuario == usuario &&
      other.empresa == empresa &&
      other.telefono == telefono &&
      other.enEliminacion == enEliminacion;

  @override
  int get hashCode =>
      Object.hash(nombre, usuario, empresa, telefono, enEliminacion);
}

/// Datos del registro con celular verificado (ADR 0045): el servidor saca el
/// teléfono del [token]; no hay usuario, contraseña ni correo en este paso.
/// [aceptacion] lleva las versiones legales y la mayoría de edad.
class DatosRegistroConCelular {
  const DatosRegistroConCelular({
    required this.token,
    required this.nombre,
    required this.apellido,
    required this.aceptacion,
    this.telefono,
    this.correo,
    this.cedula,
  });

  final TokenDeVerificacion token;
  final String nombre;
  final String apellido;
  final AceptacionLegal aceptacion;

  /// El otro contacto, opcional y sin verificar (ADR 0087): el celular
  /// (E.164) si se verificó un correo, o el correo si se verificó un celular.
  /// Se verifica después en «Recuperar tu cuenta». El servidor ignora el que
  /// coincide con el tipo del token.
  final String? telefono;
  final String? correo;

  /// Número de la cédula de identidad, con complemento y extensión si los
  /// tiene (`1234567-1A LP`). La API lo exige (ADR 0056; ADR 0093 de
  /// `agroya-web`); viaja como `documento_identidad` de tipo `ci`.
  final String? cedula;

  @override
  String toString() => 'DatosRegistroConCelular(•••)';
}

/// Lo que la persona completa con la sesión abierta (`falta` del servidor).
enum PasoPendienteRegistro {
  documento,
  correo,

  /// Texto nuevo del servidor que esta versión no conoce.
  desconocido,
}

/// Registro con celular completado: la sesión ya está abierta y [falta] dice
/// qué debe completar la persona.
class RegistroConCelularResultado {
  const RegistroConCelularResultado({
    required this.sesion,
    required this.falta,
  });

  final SesionCliente sesion;
  final List<PasoPendienteRegistro> falta;
}

/// Por qué falló el registro con celular. Son tipos, no mensajes: la interfaz
/// pone el texto.
sealed class RegistroConCelularFalla implements Exception {
  const RegistroConCelularFalla();

  @override
  String toString() => '$runtimeType';
}

/// `422 token_de_verificacion_invalido`: hay que verificar el celular de nuevo.
final class RegistroTokenInvalido extends RegistroConCelularFalla {
  const RegistroTokenInvalido();
}

/// `409 cuenta_ya_registrada`: la persona solo inicia sesión.
final class RegistroCuentaYaRegistrada extends RegistroConCelularFalla {
  const RegistroCuentaYaRegistrada();
}

/// `422 version_legal_desactualizada`: [vigentes] para aceptarlas de nuevo.
final class RegistroVersionLegalDesactualizada extends RegistroConCelularFalla {
  const RegistroVersionLegalDesactualizada(this.vigentes);

  final VersionesLegales vigentes;
}

/// `429`: demasiados intentos; [esperaSegundos] sale de `Retry-After`.
final class RegistroDemasiadosIntentos extends RegistroConCelularFalla {
  const RegistroDemasiadosIntentos({this.esperaSegundos});

  final int? esperaSegundos;
}

/// `503 canal_no_disponible`: el acceso por celular está apagado.
final class RegistroNoDisponible extends RegistroConCelularFalla {
  const RegistroNoDisponible();
}

/// Sin red o el servidor no respondió.
final class RegistroSinConexion extends RegistroConCelularFalla {
  const RegistroSinConexion();
}

/// Cualquier otra respuesta inesperada (incluye `422` de validación).
final class RegistroDesconocido extends RegistroConCelularFalla {
  const RegistroDesconocido();
}

/// Acceso del cliente: primer uso, entrada y registro con el celular
/// verificado, y cierre. Online-first (ADR 0009): entrar y registrarse
/// requieren red. Las pantallas solo conocen esta interfaz.
abstract interface class AccesoRepositorio {
  /// Sesión guardada en el dispositivo, o `null` si no hay nadie dentro.
  Future<SesionCliente?> sesionActual();

  /// `true` cuando la persona ya recorrió la presentación inicial.
  Future<bool> onboardingVisto();

  Future<void> marcarOnboardingVisto();

  /// Crea la cuenta con el celular ya verificado (sin usuario ni contraseña)
  /// y deja la sesión iniciada. Lanza una [RegistroConCelularFalla].
  Future<RegistroConCelularResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  );

  /// Entra a la cuenta existente del celular ya verificado, sin usuario ni
  /// contraseña (ADR 0045, etapa 2). No lanza: devuelve la sesión abierta,
  /// [EntradaConCelularSinCuenta] (seguir al registro con el mismo [token])
  /// o [EntradaConCelularFallida] con su motivo.
  Future<EntradaConCelularResultado<SesionCliente>> entrarConCelular(
    TokenDeVerificacion token,
  );

  Future<void> cerrarSesion();
}
