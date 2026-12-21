import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import '../../../nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion;
import '../../../nucleo/auth/cuenta/domain/entrada_con_celular.dart';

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

/// Lo que la persona completa con la sesión abierta (`falta` del servidor).
enum PasoPendienteRegistro {
  documento,
  correo,

  /// Texto nuevo del servidor que esta versión no conoce.
  desconocido,
}

/// Registro del cliente completado: su sesión y los pasos que le faltan
/// (`falta` del servidor).
typedef RegistroClienteResultado =
    RegistroConCelularResultado<SesionCliente, List<PasoPendienteRegistro>>;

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
  Future<RegistroClienteResultado> registrarConCelular(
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
