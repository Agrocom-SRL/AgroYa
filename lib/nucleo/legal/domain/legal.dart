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
  const ContactoSoporte({this.correo, this.telefono});

  final String? correo;
  final String? telefono;

  bool get vacio => correo == null && telefono == null;

  @override
  bool operator ==(Object other) =>
      other is ContactoSoporte &&
      other.correo == correo &&
      other.telefono == telefono;

  @override
  int get hashCode => Object.hash(correo, telefono);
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

/// Una sección de un documento legal: título opcional, párrafos y viñetas.
class SeccionLegal {
  const SeccionLegal({
    this.titulo,
    this.parrafos = const [],
    this.items = const [],
  });

  final String? titulo;
  final List<String> parrafos;
  final List<String> items;
}

/// La versión vigente de un documento legal o de ayuda, con su texto
/// completo (`GET /api/legal/documentos/{clave}`, esquema `DocumentoLegal`,
/// ADR 0099 punto 7). [desdeCache] dice que vino de lo último guardado en el
/// teléfono porque no hubo red.
class TextoLegal {
  const TextoLegal({
    required this.clave,
    required this.version,
    required this.titulo,
    this.vigenteDesde,
    this.introduccion = const [],
    this.secciones = const [],
    this.desdeCache = false,
  });

  final String clave;
  final String version;
  final String? vigenteDesde;
  final String titulo;
  final List<String> introduccion;
  final List<SeccionLegal> secciones;
  final bool desdeCache;

  TextoLegal comoCache() => TextoLegal(
    clave: clave,
    version: version,
    titulo: titulo,
    vigenteDesde: vigenteDesde,
    introduccion: introduccion,
    secciones: secciones,
    desdeCache: true,
  );
}

/// Claves de los documentos legales y de ayuda que publica el servidor.
abstract final class ClavesLegales {
  static const terminos = 'terminos';
  static const privacidad = 'privacidad';
  static const eliminacionCuenta = 'eliminacion_cuenta';
  static const preguntasFrecuentes = 'preguntas_frecuentes';
  static const soporte = 'soporte';
}

/// El texto vigente de los documentos legales, leído de la API pública (sin
/// token). Sin red devuelve lo último guardado ([TextoLegal.desdeCache]); si
/// nunca se guardó, lanza [LegalExcepcion].
abstract interface class DocumentosLegalesRepositorio {
  Future<TextoLegal> documento(String clave);
}

/// Dónde se guarda el último cuerpo leído de cada documento, para mostrarlo
/// sin conexión.
abstract interface class CacheDocumentosLegales {
  Future<Object?> leer(String clave);
  Future<void> guardar(String clave, Object cuerpo);
}

/// Cache en memoria (pruebas y demo).
class CacheDocumentosLegalesMemoria implements CacheDocumentosLegales {
  final _datos = <String, Object>{};

  @override
  Future<Object?> leer(String clave) async => _datos[clave];

  @override
  Future<void> guardar(String clave, Object cuerpo) async =>
      _datos[clave] = cuerpo;
}
