import 'package:dio/dio.dart';

import '../marketplace/dominio/falla.dart';
import 'api_client.dart';
import 'api_excepcion.dart';

/// Ejecuta una llamada a [ApiClient] y traduce sus [ApiExcepcion] a la
/// falla de dominio que la pantalla sabe mostrar.
typedef TraductorDeFallas = Future<T> Function<T>(Future<T> Function() llamada);

/// Puerta de las implementaciones de red de la superficie del proveedor
/// hacia [ApiClient]: devuelve JSON ya decodificado y traduce los fallos de
/// red a [FallaMarketplace] (`SinConexion` u `OperacionRechazada`, con un
/// mensaje en español que la pantalla puede mostrar tal cual).
///
/// Es el único punto de la superficie del proveedor que conoce `dio`; los
/// repositorios de cada feature trabajan con mapas JSON y con el dominio.
///
/// Es la única puerta HTTP de la app (ADR 0060, fase 4): fuera de
/// `nucleo/api` ninguna clase envuelve [ApiClient]. Una app que traduce sus
/// fallos de otro modo (el cliente, con `OfertaCambio` y `ChatCerrado`)
/// pasa su propio [TraductorDeFallas] en `proteger`.
class MarketplaceHttp {
  MarketplaceHttp(
    this._api, {
    TraductorDeFallas proteger = MarketplaceHttp.proteger,
  }) : _proteger = proteger;

  final ApiClient _api;
  final TraductorDeFallas _proteger;

  /// Clave del mapa que devuelve [enviar] con `conflictoComoExito` ante un
  /// `409`.
  static const claveConflicto = 'conflicto';

  Future<Map<String, dynamic>> obtener(
    String ruta, {
    Map<String, dynamic>? query,
  }) => _proteger(() async {
    final r = await _api.get(ruta, query: query);
    return _mapa(r.data);
  });

  /// Como [obtener], pero un `404` devuelve `null` en vez de fallar: sirve
  /// para recursos que pueden no existir (el reclamo de un servicio).
  Future<Map<String, dynamic>?> obtenerOpcional(String ruta) =>
      _proteger(() async {
        try {
          final r = await _api.get(ruta);
          return _mapa(r.data);
        } on ApiExcepcionServidor catch (e) {
          if (e.codigo == 404) return null;
          rethrow;
        }
      });

  /// Envía un `POST`. Con [conflictoComoExito], un `409` (la operación ya
  /// estaba registrada) devuelve `{conflicto: true}` en vez de fallar: así un
  /// reintento idempotente no se ve como error.
  Future<Map<String, dynamic>> enviar(
    String ruta, {
    Object? datos,
    bool conflictoComoExito = false,
  }) => _proteger(() async {
    try {
      final r = await _api.post(ruta, data: datos);
      return _mapa(r.data);
    } on ApiExcepcionServidor catch (e) {
      if (conflictoComoExito && e.codigo == 409) return {claveConflicto: true};
      rethrow;
    }
  });

  Future<Map<String, dynamic>> guardar(String ruta, {Object? datos}) =>
      _proteger(() async {
        final r = await _api.put(ruta, data: datos);
        return _mapa(r.data);
      });

  /// Envía un `PATCH` (cambia solo los campos que llegan de un recurso propio).
  Future<Map<String, dynamic>> parchar(String ruta, {Object? datos}) =>
      _proteger(() async {
        final r = await _api.patch(ruta, data: datos);
        return _mapa(r.data);
      });

  /// Borra un recurso (`DELETE`); las respuestas `204` no traen cuerpo.
  Future<void> borrar(String ruta) => _proteger(() async {
    await _api.delete(ruta);
  });

  /// Descarga un archivo (una foto) con la sesión del dispositivo.
  Future<List<int>> descargar(String ruta) =>
      _proteger(() => _api.getBytes(ruta));

  /// Sube un archivo (multipart) con sus campos de texto. Con [reemplazar]
  /// la ruta es `PUT` en el contrato, pero PHP solo parsea multipart en
  /// `POST`: se envía `POST` con `_method=PUT` (method spoofing de Laravel).
  /// [alAvanzar] recibe cuánto se envió, de 0 a 1.
  Future<Map<String, dynamic>> subir(
    String ruta, {
    required Map<String, Object?> campos,
    required String campoArchivo,
    required List<int> bytes,
    String nombreArchivo = 'foto.jpg',
    bool reemplazar = false,
    void Function(double avance)? alAvanzar,
  }) => _proteger(() async {
    final formulario = FormData.fromMap({
      for (final e in campos.entries)
        if (e.value != null) e.key: e.value,
      if (reemplazar) '_method': 'PUT',
      campoArchivo: MultipartFile.fromBytes(bytes, filename: nombreArchivo),
    });
    final r = alAvanzar == null
        ? await _api.post(ruta, data: formulario)
        : await _api.postConProgreso(
            ruta,
            data: formulario,
            alEnviar: (enviados, total) {
              if (total > 0) alAvanzar(enviados / total);
            },
          );
    return _mapa(r.data);
  });

  /// Sube varios archivos (multipart) bajo el mismo campo, como
  /// `capturas[]` de un ticket de soporte, con sus campos de texto.
  Future<Map<String, dynamic>> subirVarios(
    String ruta, {
    required Map<String, Object?> campos,
    required String campoArchivos,
    required List<List<int>> archivos,
    String extension = 'jpg',
  }) => _proteger(() async {
    final formulario = FormData();
    for (final e in campos.entries) {
      if (e.value != null) formulario.fields.add(MapEntry(e.key, '${e.value}'));
    }
    for (var i = 0; i < archivos.length; i++) {
      formulario.files.add(
        MapEntry(
          campoArchivos,
          MultipartFile.fromBytes(
            archivos[i],
            filename: 'captura-$i.$extension',
          ),
        ),
      );
    }
    final r = await _api.post(ruta, data: formulario);
    return _mapa(r.data);
  });

  /// Ejecuta [llamada] y convierte cualquier [ApiExcepcion] en la falla de
  /// dominio equivalente. Las fallas de dominio ya traducidas pasan intactas.
  static Future<T> proteger<T>(Future<T> Function() llamada) async {
    try {
      return await llamada();
    } on ApiExcepcionRed {
      throw const SinConexion();
    } on ApiExcepcionServidor catch (e) {
      throw OperacionRechazada(
        mensajeDeServidor(e.codigo, e.cuerpo),
        codigo: e.codigo,
        motivo: codigoDeConflicto(e.cuerpo),
        errores: erroresPorCampo(e.cuerpo),
        detalle: e.cuerpo is Map
            ? Map<String, dynamic>.from(e.cuerpo as Map)
            : null,
      );
    } on ApiExcepcionDesconocida {
      throw const OperacionRechazada(_mensajeGenerico);
    }
  }

  static const _mensajeGenerico =
      'No pudimos completar la operación. Vuelve a intentarlo en un momento.';

  static Map<String, dynamic> _mapa(Object? datos) =>
      datos is Map ? Map<String, dynamic>.from(datos) : <String, dynamic>{};

  /// El `codigo` de un `409` o `403` (`oferta_no_vigente`,
  /// `solicitud_ya_adjudicada`, `proveedor_no_habilitado`...), si viene.
  static String? codigoDeConflicto(Object? cuerpo) {
    if (cuerpo is Map && cuerpo['codigo'] is String) {
      return cuerpo['codigo'] as String;
    }
    return null;
  }

  /// Mensaje en español para una respuesta de error del servidor. Un `422` o
  /// un conflicto traen el motivo escrito por el servidor; el resto, un texto
  /// fijo según el código, para no mostrar jerga técnica.
  static String mensajeDeServidor(int codigo, Object? cuerpo) {
    final propio = _mensaje(cuerpo);
    return switch (codigo) {
      401 => 'Tu sesión venció. Ingresa de nuevo.',
      403 => propio ?? 'Esta cuenta no tiene permiso para hacer esto.',
      404 => 'No encontramos lo que buscas. Puede haber cambiado.',
      409 =>
        propio ??
            'Esto cambió mientras lo mirabas. Actualiza y vuelve a intentarlo.',
      422 => propio ?? 'Revisa los datos y vuelve a intentarlo.',
      429 => 'Demasiados intentos. Espera un momento y vuelve a intentarlo.',
      >= 500 => 'Tuvimos un problema. Vuelve a intentarlo en un momento.',
      _ => _mensajeGenerico,
    };
  }

  static String? _mensaje(Object? cuerpo) {
    if (cuerpo is Map && cuerpo['message'] is String) {
      final m = (cuerpo['message'] as String).trim();
      if (m.isNotEmpty) return m;
    }
    return null;
  }

  /// Errores por campo de un `422`: `{campo: primer mensaje}`.
  static Map<String, String> erroresPorCampo(Object? cuerpo) {
    final salida = <String, String>{};
    if (cuerpo is Map && cuerpo['errors'] is Map) {
      (cuerpo['errors'] as Map).forEach((campo, mensajes) {
        if (mensajes is List && mensajes.isNotEmpty) {
          salida['$campo'] = '${mensajes.first}';
        }
      });
    }
    return salida;
  }
}
