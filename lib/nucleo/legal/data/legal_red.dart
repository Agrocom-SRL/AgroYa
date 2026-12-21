import '../../api/api_client.dart';
import '../../api/api_excepcion.dart';
import '../domain/legal.dart';
import 'cache_documentos_legales_preferencias.dart';

/// Traduce las respuestas de la API sobre las versiones legales: el cuerpo de
/// `GET /api/legal/vigentes` y el `422 version_legal_desactualizada` del
/// registro (esquemas `VersionesLegales` y `VersionLegalDesactualizada`).
abstract final class MapeoLegal {
  static const codigoDesactualizada = 'version_legal_desactualizada';

  /// `null` si el cuerpo no trae los dos documentos con su versión y su URL.
  static VersionesLegales? vigentes(Object? cuerpo) {
    if (cuerpo is! Map) return null;
    final terminos = _documento(cuerpo['terminos']);
    final privacidad = _documento(cuerpo['privacidad']);
    if (terminos == null || privacidad == null) return null;
    final edad = cuerpo['edad_minima'];
    return VersionesLegales(
      terminos: terminos,
      privacidad: privacidad,
      edadMinima: edad is int ? edad : 18,
      contacto: _contacto(cuerpo['contacto']),
    );
  }

  static ContactoSoporte _contacto(Object? valor) {
    if (valor is! Map) return const ContactoSoporte();
    String? canal(String clave) {
      final v = valor[clave];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    return ContactoSoporte(
      correo: canal('correo'),
      telefono: canal('telefono'),
    );
  }

  /// Las vigentes de un `422 version_legal_desactualizada`, o `null` si el
  /// error es otro.
  static VersionesLegales? desactualizada(Object? cuerpo) {
    if (cuerpo is! Map || cuerpo['codigo'] != codigoDesactualizada) {
      return null;
    }
    return vigentes(cuerpo['vigentes']);
  }

  /// `legal_pendiente` de la sesión: `null` si la cuenta está al día (campo
  /// `null`, ausente o sin ningún documento válido).
  static LegalPendiente? pendiente(Object? cuerpo) {
    final valor = cuerpo is Map ? cuerpo['legal_pendiente'] : null;
    if (valor is! Map) return null;
    final pendiente = LegalPendiente(
      terminos: _documento(valor['terminos']),
      privacidad: _documento(valor['privacidad']),
    );
    return pendiente.vacio ? null : pendiente;
  }

  /// El cuerpo de `GET /api/legal/documentos/{clave}` (esquema
  /// `DocumentoLegal`): `null` si no trae clave, versión y un título.
  static TextoLegal? texto(Object? cuerpo) {
    if (cuerpo is! Map) return null;
    final clave = cuerpo['clave'];
    final version = cuerpo['version'];
    final contenido = cuerpo['contenido'];
    if (clave is! String || version is! String || version.isEmpty) {
      return null;
    }
    if (contenido is! Map) return null;
    final titulo = contenido['titulo'];
    if (titulo is! String || titulo.trim().isEmpty) return null;
    final secciones = contenido['secciones'];
    final desde = cuerpo['vigente_desde'];
    return TextoLegal(
      clave: clave,
      version: version,
      vigenteDesde: desde is String ? desde : null,
      titulo: titulo.trim(),
      introduccion: _textos(contenido['introduccion']),
      secciones: [
        if (secciones is List)
          for (final s in secciones)
            if (s is Map) _seccion(s),
      ].whereType<SeccionLegal>().toList(),
    );
  }

  /// El mapa de `GET /api/legal/documentos` (clave => documento); omite lo
  /// que no se pudo leer.
  static Map<String, TextoLegal> documentos(Object? cuerpo) {
    if (cuerpo is! Map) return const {};
    return {
      for (final entrada in cuerpo.entries)
        '${entrada.key}': ?texto(entrada.value),
    };
  }

  static SeccionLegal? _seccion(Map<dynamic, dynamic> s) {
    final titulo = s['titulo'];
    final seccion = SeccionLegal(
      titulo: titulo is String && titulo.trim().isNotEmpty
          ? titulo.trim()
          : null,
      parrafos: _textos(s['parrafos']),
      items: _textos(s['items']),
    );
    return seccion.titulo == null &&
            seccion.parrafos.isEmpty &&
            seccion.items.isEmpty
        ? null
        : seccion;
  }

  /// Un texto o una lista de textos; descarta vacíos y lo que no es texto.
  static List<String> _textos(Object? valor) {
    final lista = valor is List ? valor : [valor];
    return [
      for (final v in lista)
        if (v is String && v.trim().isNotEmpty) v.trim(),
    ];
  }

  static DocumentoLegal? _documento(Object? valor) {
    if (valor is! Map) return null;
    final version = valor['version'];
    final url = valor['url'];
    if (version is! String || version.isEmpty || url is! String) return null;
    final desde = valor['vigente_desde'];
    return DocumentoLegal(
      version: version,
      url: url,
      vigenteDesde: desde is String ? desde : null,
    );
  }
}

/// `GET /api/legal/vigentes` contra la API. Es pública: no necesita sesión.
class LegalRed
    implements
        LegalRepositorio,
        ReaceptacionLegalRepositorio,
        DocumentosLegalesRepositorio {
  LegalRed(this._api, {CacheDocumentosLegales? cache})
    : _cache = cache ?? CacheDocumentosLegalesPreferencias();

  final ApiClient _api;
  final CacheDocumentosLegales _cache;

  /// `GET /api/legal/documentos/{clave}`. Guarda el cuerpo para mostrarlo
  /// sin conexión; sin red (o con un error del servidor) devuelve lo último
  /// guardado, y si no hay nada lanza [LegalExcepcion].
  @override
  Future<TextoLegal> documento(String clave) async {
    try {
      final r = await _api.get(
        '/api/legal/documentos/${Uri.encodeComponent(clave)}',
      );
      final texto = MapeoLegal.texto(r.data);
      if (texto == null) {
        throw const LegalExcepcion(MotivoFalloLegal.desconocido);
      }
      try {
        await _cache.guardar(clave, r.data as Object);
      } on Object {
        // Sin cache el documento se muestra igual.
      }
      return texto;
    } on ApiExcepcionRed {
      return _desdeCache(clave, MotivoFalloLegal.sinConexion);
    } on ApiExcepcion {
      return _desdeCache(clave, MotivoFalloLegal.desconocido);
    } on LegalExcepcion catch (e) {
      return _desdeCache(clave, e.motivo);
    }
  }

  Future<TextoLegal> _desdeCache(String clave, MotivoFalloLegal motivo) async {
    Object? guardado;
    try {
      guardado = await _cache.leer(clave);
    } on Object {
      guardado = null;
    }
    final texto = MapeoLegal.texto(guardado);
    if (texto == null) throw LegalExcepcion(motivo);
    return texto.comoCache();
  }

  @override
  Future<VersionesLegales> vigentes() async {
    try {
      final r = await _api.get('/api/legal/vigentes');
      final vigentes = MapeoLegal.vigentes(r.data);
      if (vigentes == null) {
        throw const LegalExcepcion(MotivoFalloLegal.desconocido);
      }
      return vigentes;
    } on ApiExcepcionRed {
      throw const LegalExcepcion(MotivoFalloLegal.sinConexion);
    } on ApiExcepcion {
      throw const LegalExcepcion(MotivoFalloLegal.desconocido);
    }
  }

  /// `legal_pendiente` de `GET /api/auth/sesion`.
  @override
  Future<LegalPendiente?> pendiente() async {
    try {
      final r = await _api.get('/api/auth/sesion');
      return MapeoLegal.pendiente(r.data);
    } on ApiExcepcionRed {
      throw const LegalExcepcion(MotivoFalloLegal.sinConexion);
    } on ApiExcepcionServidor catch (e) {
      throw LegalExcepcion(_motivo(e));
    } on ApiExcepcion {
      throw const LegalExcepcion(MotivoFalloLegal.desconocido);
    }
  }

  /// `POST /api/cuenta/aceptaciones`. El cuerpo lleva las dos versiones: la
  /// de un documento que no está pendiente es la vigente de
  /// `GET /api/legal/vigentes`.
  @override
  Future<void> aceptar(LegalPendiente pendiente) async {
    try {
      var terminos = pendiente.terminos;
      var privacidad = pendiente.privacidad;
      if (terminos == null || privacidad == null) {
        final vigentes = await this.vigentes();
        terminos ??= vigentes.terminos;
        privacidad ??= vigentes.privacidad;
      }
      await _api.post(
        '/api/cuenta/aceptaciones',
        data: {
          'terminos_version': terminos.version,
          'privacidad_version': privacidad.version,
        },
      );
    } on ApiExcepcionRed {
      throw const LegalExcepcion(MotivoFalloLegal.sinConexion);
    } on ApiExcepcionServidor catch (e) {
      final nuevas = e.codigo == 422
          ? MapeoLegal.desactualizada(e.cuerpo)
          : null;
      if (nuevas != null) throw VersionLegalDesactualizada(nuevas);
      throw LegalExcepcion(_motivo(e));
    } on ApiExcepcion {
      throw const LegalExcepcion(MotivoFalloLegal.desconocido);
    }
  }

  static MotivoFalloLegal _motivo(ApiExcepcionServidor e) {
    final cuerpo = e.cuerpo;
    return e.codigo == 403 &&
            cuerpo is Map &&
            cuerpo['codigo'] == 'cuenta_en_eliminacion'
        ? MotivoFalloLegal.cuentaEnEliminacion
        : MotivoFalloLegal.desconocido;
  }
}
