/// Un documento legal vigente (términos o política de privacidad) tal como
/// lo publica `GET /api/legal/vigentes`: su versión (`AAAA-N`), desde cuándo
/// rige y la dirección de su página pública.
class DocumentoLegal {
  const DocumentoLegal({
    required this.version,
    required this.url,
    this.vigenteDesde,
  });

  /// Lo que el registro envía como versión aceptada.
  final String version;

  /// Página pública del documento, sin sesión.
  final String url;

  /// Fecha (`AAAA-MM-DD`) desde la que rige; solo se muestra.
  final String? vigenteDesde;

  @override
  bool operator ==(Object other) =>
      other is DocumentoLegal &&
      other.version == version &&
      other.url == url &&
      other.vigenteDesde == vigenteDesde;

  @override
  int get hashCode => Object.hash(version, url, vigenteDesde);
}

/// Canales de soporte del titular (`contacto` de `GET /api/legal/vigentes`);
/// cada uno es nulo mientras no está configurado.
class ContactoSoporte {
  const ContactoSoporte({this.correo, this.telefono, this.whatsapp});

  final String? correo;
  final String? telefono;
  final String? whatsapp;

  bool get vacio => correo == null && telefono == null && whatsapp == null;

  @override
  bool operator ==(Object other) =>
      other is ContactoSoporte &&
      other.correo == correo &&
      other.telefono == telefono &&
      other.whatsapp == whatsapp;

  @override
  int get hashCode => Object.hash(correo, telefono, whatsapp);
}

/// Las versiones vigentes de los términos y la privacidad, más la edad
/// mínima que el registro pide declarar y el contacto de soporte. Cada documento tiene su versión
/// propia. La app no decide nada con esto: lo muestra y envía las versiones
/// que la persona aceptó; el servidor dice si siguen vigentes.
class VersionesLegales {
  const VersionesLegales({
    required this.terminos,
    required this.privacidad,
    required this.edadMinima,
    this.contacto = const ContactoSoporte(),
  });

  final DocumentoLegal terminos;
  final DocumentoLegal privacidad;
  final int edadMinima;
  final ContactoSoporte contacto;

  @override
  bool operator ==(Object other) =>
      other is VersionesLegales &&
      other.terminos == terminos &&
      other.privacidad == privacidad &&
      other.edadMinima == edadMinima &&
      other.contacto == contacto;

  @override
  int get hashCode => Object.hash(terminos, privacidad, edadMinima, contacto);
}

/// Lo que la persona declaró y aceptó en el registro, tal como viaja en
/// `POST /api/clientes/registro` y `POST /api/proveedores/registro`:
/// `mayor_de_edad` siempre `true` (sin la casilla no se envía) y las
/// versiones de los documentos que la app mostró.
class AceptacionLegal {
  const AceptacionLegal({
    required this.terminosVersion,
    required this.privacidadVersion,
  });

  /// Arma la aceptación con las versiones que la persona vio.
  factory AceptacionLegal.de(VersionesLegales vigentes) => AceptacionLegal(
    terminosVersion: vigentes.terminos.version,
    privacidadVersion: vigentes.privacidad.version,
  );

  final String terminosVersion;
  final String privacidadVersion;

  /// Los campos del cuerpo del registro.
  Map<String, Object> aCuerpo() => {
    'mayor_de_edad': true,
    'acepta_terminos_version': terminosVersion,
    'acepta_privacidad_version': privacidadVersion,
  };
}

/// `422 version_legal_desactualizada`: la app mostró un texto viejo. No se
/// creó nada; [vigentes] trae las versiones nuevas para mostrarlas y pedir
/// que se acepten de nuevo.
class VersionLegalDesactualizada implements Exception {
  const VersionLegalDesactualizada(this.vigentes);

  final VersionesLegales vigentes;

  @override
  String toString() => 'VersionLegalDesactualizada';
}

enum MotivoFalloLegal { sinConexion, desconocido, cuentaEnEliminacion }

/// No se pudieron leer las versiones vigentes.
class LegalExcepcion implements Exception {
  const LegalExcepcion(this.motivo);

  final MotivoFalloLegal motivo;

  @override
  String toString() => 'LegalExcepcion(${motivo.name})';
}

/// Validación local del correo de respaldo: solo evita un viaje de red
/// inútil; el servidor vuelve a validar (formato y que no esté en uso).
abstract final class ReglasCorreo {
  static final _formato = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static bool esValido(String valor) => _formato.hasMatch(valor.trim());
}

/// Las versiones legales vigentes (`GET /api/legal/vigentes`, sin token).
/// Registrarse es en línea, sin outbox: sin red, lanza [LegalExcepcion].
abstract interface class LegalRepositorio {
  Future<VersionesLegales> vigentes();
}

/// Los documentos que la cuenta con sesión todavía no aceptó en su versión
/// vigente (`legal_pendiente` de la sesión, ADR 0077 de la API). Solo trae
/// los pendientes; la app no compara versiones, muestra lo que llega.
class LegalPendiente {
  const LegalPendiente({this.terminos, this.privacidad});

  final DocumentoLegal? terminos;
  final DocumentoLegal? privacidad;

  bool get vacio => terminos == null && privacidad == null;

  @override
  bool operator ==(Object other) =>
      other is LegalPendiente &&
      other.terminos == terminos &&
      other.privacidad == privacidad;

  @override
  int get hashCode => Object.hash(terminos, privacidad);
}

/// Re-aceptación de los documentos legales por una cuenta con sesión
/// (`legal_pendiente` en `GET /api/auth/sesion` y `POST /api/cuenta/aceptaciones`).
/// Lo implementan `LegalRed` y `LegalDemo`.
abstract interface class ReaceptacionLegalRepositorio {
  /// Lo pendiente de aceptar, o `null` si la cuenta está al día. Lanza
  /// [LegalExcepcion] si no se pudo leer.
  Future<LegalPendiente?> pendiente();

  /// Acepta las versiones de [pendiente]. Lanza [VersionLegalDesactualizada]
  /// si cambiaron mientras la persona leía y [LegalExcepcion] si falla.
  Future<void> aceptar(LegalPendiente pendiente);
}
