import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion;
import 'package:agroya/nucleo/legal/domain/legal.dart';

/// Datos del registro con el contacto verificado (ADR 0045), comunes a las
/// dos apps (ADR 0060, fase 1a): el servidor saca el teléfono o el correo del
/// [token]; no hay usuario ni contraseña. En el operador el tipo de
/// proveedor no se envía: el servidor usa `independiente`.
class DatosRegistroConCelular {
  const DatosRegistroConCelular({
    required this.token,
    required this.nombre,
    required this.apellido,
    required this.aceptacion,
    this.telefono,
    this.correo,
    this.cedula,
    this.empresa,
  });

  final TokenDeVerificacion token;
  final String nombre;
  final String apellido;

  /// `mayor_de_edad` y las versiones legales aceptadas.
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

  /// Empresa o razón social de referencia, opcional y sin verificar (hasta
  /// 150 caracteres; ADR 0096 de `agroya-web`). Viaja como `empresa` solo si
  /// se escribió.
  final String? empresa;

  @override
  String toString() => 'DatosRegistroConCelular(•••)';
}

/// Registro completado: la sesión ya está abierta. [S] es la sesión de la
/// app y [P] lo que sigue según su API: en el cliente, los pasos que faltan
/// (`falta`); en el operador, el `siguiente_paso` del servidor (`null` si
/// esta versión no lo conoce).
class RegistroConCelularResultado<S, P> {
  const RegistroConCelularResultado({
    required this.sesion,
    required this.siguiente,
  });

  final S sesion;
  final P siguiente;
}

/// Por qué falló el registro. Son tipos, no mensajes: la interfaz pone el
/// texto.
sealed class RegistroConCelularFalla implements Exception {
  const RegistroConCelularFalla();

  @override
  String toString() => '$runtimeType';
}

/// `422 token_de_verificacion_invalido`: hay que verificar el contacto de
/// nuevo.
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
