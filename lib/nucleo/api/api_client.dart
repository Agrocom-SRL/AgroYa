// Infraestructura pura: NUNCA se llama desde un bloc ni desde presentation/.
// Lo usan los repositorios de nucleo/sync (y de nucleo/catalogo) y las
// implementaciones de red del flavor cliente (`cliente/*/data/`, online-first).
// En operador, si un bloc necesita datos, los pide al repositorio
// local (drift), nunca acá directo — invariante 1 de CLAUDE.md.
//
// Ver docs/decisiones/0001-cliente-api-manual-con-dio.md de este repo.

import 'package:dio/dio.dart';

import 'api_excepcion.dart';
import 'interceptores/auth_interceptor.dart';
import '../auth/token_store.dart';
import '../flavor.dart';
import '../version/data/version_red.dart';

class ApiClient {
  /// [dio] permite a las pruebas inyectar un adaptador falso.
  /// Con [flavor] cada petición lleva `X-App`, `X-App-Plataforma` y
  /// `X-App-Version` (ADR 0099); [plataforma] y [version] los fijan las
  /// pruebas.
  ApiClient({
    required String baseUrl,
    required TokenStore tokenStore,
    Dio? dio,
    Flavor? flavor,
    String? plataforma,
    Future<String> Function()? version,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl,
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 30),
               headers: {'Accept': 'application/json'},
             ),
           ) {
    _dio.interceptors.add(AuthInterceptor(tokenStore));
    if (flavor != null) {
      _dio.interceptors.add(
        CabecerasAppInterceptor(
          app: flavor.name,
          plataforma: plataforma,
          version: version,
        ),
      );
    }
  }

  final Dio _dio;

  /// Se invoca cuando un request autenticado recibe `401` (token vencido o
  /// revocado). Quien lo asigna decide qué hacer: el flavor cliente borra el
  /// token y vuelve al acceso. No se invoca para `POST /api/auth/token`.
  void Function()? alSesionExpirada;

  /// Se invoca con `426 actualizacion_requerida` (la app está bajo la versión
  /// mínima), con la `url_tienda` si vino.
  void Function(String? urlTienda)? alActualizacionRequerida;

  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query}) =>
      _envolver(() => _dio.get(path, queryParameters: query));

  Future<Response<dynamic>> post(String path, {Object? data}) =>
      _envolver(() => _dio.post(path, data: data));

  /// `POST` de un formulario con archivos que informa cuánto lleva enviado.
  Future<Response<dynamic>> postConProgreso(
    String path, {
    required FormData data,
    required void Function(int enviados, int total) alEnviar,
  }) => _envolver(() => _dio.post(path, data: data, onSendProgress: alEnviar));

  Future<Response<dynamic>> patch(String path, {Object? data}) =>
      _envolver(() => _dio.patch(path, data: data));

  Future<Response<dynamic>> put(String path, {Object? data}) =>
      _envolver(() => _dio.put(path, data: data));

  /// Descarga un archivo (una foto) con la sesión del dispositivo.
  Future<List<int>> getBytes(String path) async {
    final r = await _envolver(
      () => _dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      ),
    );
    return (r.data as List<int>?) ?? const [];
  }

  Future<Response<dynamic>> delete(String path) =>
      _envolver(() => _dio.delete(path));

  Future<Response<dynamic>> _envolver(
    Future<Response<dynamic>> Function() llamada,
  ) async {
    try {
      return await llamada();
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 &&
          e.requestOptions.path != '/api/auth/token') {
        alSesionExpirada?.call();
      }
      if (e.response?.statusCode == 426 &&
          MapeoVersion.esActualizacionRequerida(e.response?.data)) {
        alActualizacionRequerida?.call(
          MapeoVersion.urlTienda(e.response?.data),
        );
      }
      throw mapearExcepcionDio(e);
    }
  }
}
