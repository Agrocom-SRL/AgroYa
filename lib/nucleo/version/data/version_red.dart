import 'dart:io';

import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../api/api_client.dart';
import '../../api/api_excepcion.dart';
import '../domain/version.dart';

/// Traduce el cuerpo de `GET /api/apps/version` y el `426
/// actualizacion_requerida`.
abstract final class MapeoVersion {
  static const codigoActualizacion = 'actualizacion_requerida';

  /// `null` si falta la mínima, la recomendada o la tienda.
  static ExigenciaVersion? exigencia(Object? cuerpo) {
    if (cuerpo is! Map) return null;
    final minima = cuerpo['minima'];
    final recomendada = cuerpo['recomendada'];
    final url = cuerpo['url_tienda'];
    if (minima is! String || recomendada is! String || url is! String) {
      return null;
    }
    return ExigenciaVersion(
      minima: minima,
      recomendada: recomendada,
      urlTienda: url,
    );
  }

  /// `true` si el cuerpo de un `426` es `actualizacion_requerida`.
  static bool esActualizacionRequerida(Object? cuerpo) =>
      cuerpo is Map && cuerpo['codigo'] == codigoActualizacion;

  /// `url_tienda` de un `426`, si vino.
  static String? urlTienda(Object? cuerpo) {
    final url = cuerpo is Map ? cuerpo['url_tienda'] : null;
    return url is String && url.isNotEmpty ? url : null;
  }
}

/// La plataforma de este teléfono, como la pide la API.
String plataformaActual() => Platform.isIOS ? 'ios' : 'android';

/// La versión instalada (`x.y.z`), leída una sola vez.
Future<String> versionInstalada() =>
    _versionInstalada ??= PackageInfo.fromPlatform().then((p) => p.version);
Future<String>? _versionInstalada;

/// Agrega `X-App`, `X-App-Plataforma` y `X-App-Version` a toda petición.
class CabecerasAppInterceptor extends Interceptor {
  CabecerasAppInterceptor({
    required this.app,
    String? plataforma,
    Future<String> Function()? version,
  }) : plataforma = plataforma ?? plataformaActual(),
       _version = version ?? versionInstalada;

  final String app;
  final String plataforma;
  final Future<String> Function() _version;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['X-App'] = app;
    options.headers['X-App-Plataforma'] = plataforma;
    try {
      options.headers['X-App-Version'] = await _version();
    } on Object {
      // Sin versión legible no se envía la cabecera; no falla la petición.
    }
    handler.next(options);
  }
}

/// `GET /api/apps/version` contra la API. Es pública.
class VersionRed implements VersionRepositorio {
  VersionRed(this._api);

  final ApiClient _api;

  @override
  Future<ExigenciaVersion> consultar({
    required String app,
    required String plataforma,
  }) async {
    try {
      final r = await _api.get(
        '/api/apps/version',
        query: {'app': app, 'plataforma': plataforma},
      );
      final exigencia = MapeoVersion.exigencia(r.data);
      if (exigencia == null) throw const VersionExcepcion();
      return exigencia;
    } on ApiExcepcion {
      throw const VersionExcepcion();
    }
  }
}
