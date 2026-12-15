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

/// Quién es el cliente ante Agrocom (`tipo` del contrato).
enum TipoCliente { persona, empresa }

/// Datos del formulario de registro del cliente. El registro es siempre de una
/// persona; con «Asociar a una empresa» envía además razón social y documento
/// fiscal (NIT) y esa persona queda como contacto principal de la empresa.
/// Siempre lleva el correo de respaldo y la [aceptacion] legal (mayoría de
/// edad y versiones de los términos y la privacidad que la persona aceptó).
class DatosRegistroCliente {
  const DatosRegistroCliente({
    required this.nombre,
    required this.telefono,
    required this.usuario,
    required this.contrasena,
    required this.correo,
    required this.aceptacion,
    this.tipo = TipoCliente.persona,
    this.razonSocial,
    this.documentoFiscal,
    this.cargo,
    this.tokenDeVerificacion,
  });

  /// `token_de_verificacion` que entregó la verificación del celular por
  /// WhatsApp (ADR 0071): el servidor saca el teléfono de él. Solo vive en
  /// memoria.
  final String? tokenDeVerificacion;

  final TipoCliente tipo;
  final String? razonSocial;
  final String? documentoFiscal;

  /// Cargo de quien se registra en la empresa; opcional. Solo se envía con
  /// `tipo` empresa: la persona queda como contacto principal.
  final String? cargo;

  final String nombre;
  final String telefono;
  final String usuario;
  final String contrasena;

  /// Correo de respaldo (`email`): ahí llega el código para recuperar el
  /// acceso o cambiar el teléfono.
  final String correo;

  /// `mayor_de_edad` y las versiones legales aceptadas.
  final AceptacionLegal aceptacion;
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
  });

  final TokenDeVerificacion token;
  final String nombre;
  final String apellido;
  final AceptacionLegal aceptacion;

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

/// Campos del acceso; sirven de clave para los errores que el servidor
/// devuelve por campo (`422`).
enum CampoAcceso {
  nombre,
  telefono,
  usuario,
  contrasena,
  razonSocial,
  documentoFiscal,
  correo,

  /// La casilla «Soy mayor de 18 años» (`mayor_de_edad`).
  mayorDeEdad,

  /// La casilla de los términos y la privacidad (versiones aceptadas).
  aceptaLegal,
}

enum MotivoFalloAcceso {
  /// Usuario o contraseña incorrectos.
  credencialesInvalidas,

  /// No hay red o el servidor no respondió. Lo escrito se conserva.
  sinConexion,

  /// El servidor rechazó uno o más campos; ver `porCampo`.
  validacion,

  /// Cualquier otra respuesta inesperada.
  desconocido,

  /// `409 cuenta_ya_registrada`: ese teléfono o documento ya tiene cuenta.
  cuentaYaRegistrada,

  /// `429`: demasiados intentos; ver `AccesoExcepcion.esperaSegundos`.
  demasiadosIntentos,

  /// `422 token_de_verificacion_invalido` o `verificacion_de_telefono_requerida`:
  /// hay que verificar el celular de nuevo (ADR 0071).
  verificacionDeTelefono,
}

class AccesoExcepcion implements Exception {
  const AccesoExcepcion(
    this.motivo, {
    this.porCampo = const {},
    this.esperaSegundos,
    this.tipoCuenta,
  });

  final MotivoFalloAcceso motivo;
  final Map<CampoAcceso, String> porCampo;

  /// `Retry-After` de un `429`, en segundos.
  final int? esperaSegundos;

  /// `tipo_cuenta` de un `409 cuenta_ya_registrada` (`cliente`, `proveedor`).
  final String? tipoCuenta;

  @override
  String toString() => 'AccesoExcepcion(${motivo.name})';
}

/// Acceso del cliente: primer uso, inicio de sesión, registro y cierre.
/// Online-first (ADR 0009): iniciar sesión y registrarse requieren red. Las
/// pantallas solo conocen esta interfaz; la contraseña no se guarda en el
/// dispositivo.
abstract interface class AccesoRepositorio {
  /// Sesión guardada en el dispositivo, o `null` si no hay nadie dentro.
  Future<SesionCliente?> sesionActual();

  /// `true` cuando la persona ya recorrió la presentación inicial.
  Future<bool> onboardingVisto();

  Future<void> marcarOnboardingVisto();

  /// Lanza [AccesoExcepcion] si no se puede entrar.
  Future<SesionCliente> iniciarSesion({
    required String usuario,
    required String contrasena,
  });

  /// Crea la cuenta y deja la sesión iniciada. Lanza [AccesoExcepcion].
  Future<SesionCliente> registrar(DatosRegistroCliente datos);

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
