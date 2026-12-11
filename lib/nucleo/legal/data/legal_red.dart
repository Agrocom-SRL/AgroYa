import '../../api/api_client.dart';
import '../../api/api_excepcion.dart';
import '../domain/legal.dart';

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
      whatsapp: canal('whatsapp'),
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
class LegalRed implements LegalRepositorio, ReaceptacionLegalRepositorio {
  LegalRed(this._api);

  final ApiClient _api;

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
