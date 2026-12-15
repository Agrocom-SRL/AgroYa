import 'dart:typed_data';

import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// Quién está dentro: lo mínimo para saludar y saber con qué rol opera.
class SesionProveedor {
  const SesionProveedor({
    required this.nombre,
    required this.usuario,
    required this.rol,
    this.enEliminacion = false,
  });

  final String nombre;
  final String usuario;

  /// `operador` o `proveedor`.
  final String rol;

  /// La cuenta está en los 7 días de gracia de su eliminación: la sesión es
  /// restringida (solo ve el estado, conserva la cuenta o cierra sesión).
  final bool enEliminacion;

  String get primerNombre => nombre.trim().split(RegExp(r'\s+')).first;

  @override
  bool operator ==(Object other) =>
      other is SesionProveedor &&
      other.nombre == nombre &&
      other.usuario == usuario &&
      other.rol == rol &&
      other.enEliminacion == enEliminacion;

  @override
  int get hashCode => Object.hash(nombre, usuario, rol, enEliminacion);
}

enum MotivoFalloAcceso {
  credencialesInvalidas,
  sinConexion,
  validacion,

  /// La cuenta existe pero no es de este flavor.
  cuentaAjena,
  desconocido,

  /// `409 cuenta_ya_registrada`: ese teléfono o documento ya tiene cuenta.
  cuentaYaRegistrada,

  /// `429`: demasiados intentos; ver `AccesoProveedorExcepcion.esperaSegundos`.
  demasiadosIntentos,

  /// `422 token_de_verificacion_invalido` o `verificacion_de_telefono_requerida`:
  /// hay que verificar el celular de nuevo (ADR 0071).
  verificacionDeTelefono,
}

class AccesoProveedorExcepcion implements Exception {
  const AccesoProveedorExcepcion(
    this.motivo, {
    this.mensaje,
    this.porCampo = const {},
    this.esperaSegundos,
    this.tipoCuenta,
  });

  final MotivoFalloAcceso motivo;
  final String? mensaje;

  /// `Retry-After` de un `429`, en segundos.
  final int? esperaSegundos;

  /// `tipo_cuenta` de un `409 cuenta_ya_registrada` (`cliente`, `proveedor`).
  final String? tipoCuenta;

  /// Errores `422` por campo de la API (`username`, `telefono`...).
  final Map<String, String> porCampo;

  @override
  String toString() => 'AccesoProveedorExcepcion(${motivo.name})';
}

/// Datos de la persona para el alta de un proveedor
/// independiente (`POST /api/proveedores/registro`), con el correo de
/// respaldo y la [aceptacion] legal (mayoría de edad y versiones aceptadas).
class DatosPersona {
  const DatosPersona({
    required this.nombres,
    required this.apellidos,
    required this.documentoIdentidad,
    required this.telefono,
    required this.usuario,
    required this.contrasena,
    required this.correo,
    required this.aceptacion,
    this.razonSocial,
    this.documentoFiscal,
    this.tokenDeVerificacion,
  });

  /// `token_de_verificacion` de la verificación del celular por WhatsApp
  /// (ADR 0071); solo vive en memoria.
  final String? tokenDeVerificacion;

  final String nombres;
  final String apellidos;
  final String documentoIdentidad;
  final String telefono;
  final String usuario;
  final String contrasena;

  /// Correo de respaldo (`email`): ahí llega el código para recuperar el
  /// acceso o cambiar el teléfono.
  final String correo;

  /// `mayor_de_edad` y las versiones legales aceptadas.
  final AceptacionLegal aceptacion;

  /// Si no se escribe, se usa el nombre completo.
  final String? razonSocial;

  /// Si no se escribe, se usa el documento de identidad.
  final String? documentoFiscal;

  String get nombreCompleto => '$nombres $apellidos'.trim();
}

/// Datos del registro con celular verificado (ADR 0045): el servidor saca el
/// teléfono del [token]; no hay usuario, contraseña ni correo en este paso.
/// El tipo de proveedor no se envía: el servidor usa `independiente`.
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

  /// `mayor_de_edad` y las versiones legales aceptadas.
  final AceptacionLegal aceptacion;

  @override
  String toString() => 'DatosRegistroConCelular(•••)';
}

/// Registro con celular completado: la sesión ya está abierta y
/// [siguientePaso] dice qué sigue (`null` si el servidor manda un valor que
/// esta versión no conoce).
class RegistroConCelularResultado {
  const RegistroConCelularResultado({
    required this.sesion,
    required this.siguientePaso,
  });

  final SesionProveedor sesion;
  final SiguientePasoProveedor? siguientePaso;
}

/// Por qué falló el registro con celular. Son tipos, no mensajes.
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

/// Cualquier otra respuesta inesperada (incluye `422` de validación, un `201`
/// sin `token` y un fallo al guardarlo).
final class RegistroDesconocido extends RegistroConCelularFalla {
  const RegistroDesconocido();
}

/// Datos del dron del alta o de «Agregar dron». Capacidad y ancho de pasada
/// son decimales exactos (ADR 0002).
class DatosDron {
  const DatosDron({
    required this.marca,
    required this.modelo,
    required this.numeroSerie,
    required this.capacidadTanqueL,
    required this.anchoPasadaM,
    this.anio,
  });

  final String marca;
  final String modelo;
  final String numeroSerie;
  final int? anio;
  final Decimal capacidadTanqueL;
  final Decimal anchoPasadaM;
}

/// Tipo de foto que el servidor pide del dron.
enum TipoFotoDron {
  frontal('frontal', 'Frontal', obligatoria: true),
  lateral('lateral', 'Lateral', obligatoria: true),
  placaSerie('placa_serie', 'Placa de serie', obligatoria: true),
  otra('otra', 'Otra', obligatoria: false);

  const TipoFotoDron(this.codigo, this.etiqueta, {required this.obligatoria});
  final String codigo;
  final String etiqueta;
  final bool obligatoria;
}

/// Una foto del dron ya comprimida a menos de 300 KB.
class FotoDronLista {
  const FotoDronLista(this.tipo, this.bytes);

  final TipoFotoDron tipo;
  final Uint8List bytes;
}

/// Acceso del operador contra la API: iniciar sesión por usuario
/// y contraseña, alta de proveedor y cierre. Requiere red (ADR 0016); la
/// contraseña no se guarda en el dispositivo.
abstract interface class AccesoProveedorRepositorio {
  /// La sesión guardada en el dispositivo, o `null`.
  Future<SesionProveedor?> sesionActual();

  /// Lanza [AccesoProveedorExcepcion].
  Future<SesionProveedor> iniciarSesion({
    required String usuario,
    required String contrasena,
  });

  /// Crea el proveedor independiente (queda `pendiente` hasta que un
  /// administrador lo aprueba). No inicia sesión. Lanza
  /// [AccesoProveedorExcepcion], o [VersionLegalDesactualizada] si las
  /// versiones aceptadas ya no son las vigentes.
  Future<void> registrar(DatosPersona datos);

  /// Crea la cuenta con el celular ya verificado (sin usuario ni contraseña)
  /// y deja la sesión iniciada. Lanza una [RegistroConCelularFalla].
  Future<RegistroConCelularResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  );

  /// Entra a la cuenta existente del celular ya verificado, sin usuario ni
  /// contraseña (ADR 0045, etapa 2). No lanza: devuelve la sesión abierta,
  /// [EntradaConCelularSinCuenta] (seguir al registro con el mismo [token])
  /// o [EntradaConCelularFallida] con su motivo.
  Future<EntradaConCelularResultado<SesionProveedor>> entrarConCelular(
    TokenDeVerificacion token,
  );

  /// Revoca el dispositivo, borra el token y descarta lo que el próximo
  /// usuario no debe ver (lo pendiente de subir se conserva).
  Future<void> cerrarSesion();
}

/// Alta de drones y de sus fotos para el proveedor de la sesión.
abstract interface class RegistroDronesRepositorio {
  /// Devuelve el id del dron creado.
  Future<int> registrarDron(DatosDron datos);

  Future<void> subirFoto(int dronId, FotoDronLista foto);
}
