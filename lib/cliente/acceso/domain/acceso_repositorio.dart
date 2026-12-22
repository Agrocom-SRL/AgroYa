import 'package:agroya/nucleo/auth/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';

/// Sesión del cliente: lo mínimo que la interfaz necesita para saludar y
/// para saber que hay alguien dentro. El token nunca sale del repositorio.
class SesionCliente implements SesionDeAcceso {
  const SesionCliente({
    required this.nombre,
    required this.usuario,
    this.empresa,
    this.telefono,
    this.enEliminacion = false,
  });

  @override
  final String nombre;
  @override
  final String usuario;
  final String? empresa;
  final String? telefono;

  @override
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

/// Acceso del cliente: el repositorio común de las dos apps (ADR 0060,
/// fase 1b) con la sesión del cliente y los pasos que le faltan tras el
/// registro. Las pantallas del cliente solo conocen este alias.
typedef AccesoCliente =
    AccesoRepositorio<SesionCliente, List<PasoPendienteRegistro>>;
