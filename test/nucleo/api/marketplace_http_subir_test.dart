// `subir(reemplazar: true)` manda `POST` con `_method=PUT`: PHP solo parsea
// multipart/form-data en `POST`, y Laravel lo trata como `PUT`.

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adaptador implements HttpClientAdapter {
  RequestOptions? pedido;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    pedido = options;
    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Token implements TokenStore {
  @override
  Future<String?> leerToken() async => null;

  @override
  Future<void> guardarToken(String token) async {}

  @override
  Future<void> borrarToken() async {}
}

Future<RequestOptions> _subir({required bool reemplazar}) async {
  final adaptador = _Adaptador();
  final http = MarketplaceHttp(
    ApiClient(
      baseUrl: 'http://api.prueba',
      tokenStore: _Token(),
      dio: Dio(BaseOptions(baseUrl: 'http://api.prueba'))
        ..httpClientAdapter = adaptador,
    ),
  );
  await http.subir(
    '/api/verificacion/selfie',
    campos: {'capturada_en': '2026-12-10T10:00:00Z'},
    campoArchivo: 'archivo',
    bytes: [1, 2, 3],
    reemplazar: reemplazar,
  );
  return adaptador.pedido!;
}

Map<String, String> _campos(RequestOptions o) => {
  for (final e in (o.data as FormData).fields) e.key: e.value,
};

void main() {
  test('subir con reemplazar usa POST con _method=PUT', () async {
    final o = await _subir(reemplazar: true);
    expect(o.method, 'POST');
    expect(o.path, '/api/verificacion/selfie');
    expect(_campos(o)['_method'], 'PUT');
    expect(_campos(o)['capturada_en'], '2026-12-10T10:00:00Z');
  });

  test('subir sin reemplazar usa POST sin _method', () async {
    final o = await _subir(reemplazar: false);
    expect(o.method, 'POST');
    expect(_campos(o).containsKey('_method'), isFalse);
  });
}
