import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';
import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

void main() {
  final catalogo = CatalogoUbicaciones.deJson(ubicacionesJson['data']);

  group('CatalogoUbicaciones.etiqueta', () {
    test('provincia y departamento con sus nombres del catálogo', () {
      expect(
        catalogo.etiqueta(departamentoCodigo: '07', provinciaCodigo: '0706'),
        'Ñuflo de Chávez, Santa Cruz',
      );
    });

    test('el municipio va delante', () {
      expect(
        catalogo.etiqueta(
          departamentoCodigo: '07',
          provinciaCodigo: '0706',
          municipio: ' Cuatro Cañadas ',
        ),
        'Cuatro Cañadas · Ñuflo de Chávez, Santa Cruz',
      );
    });

    test('con solo el departamento muestra solo el departamento', () {
      expect(catalogo.etiqueta(departamentoCodigo: '07'), 'Santa Cruz');
    });

    test('sin catálogo muestra el municipio, o nada', () {
      expect(
        CatalogoUbicaciones.vacio.etiqueta(
          departamentoCodigo: '07',
          municipio: 'Warnes',
        ),
        'Warnes',
      );
      expect(
        CatalogoUbicaciones.vacio.etiqueta(departamentoCodigo: '07'),
        isNull,
      );
    });

    test('ignora los códigos que no conoce', () {
      expect(
        catalogo.etiqueta(departamentoCodigo: '99', provinciaCodigo: '9901'),
        isNull,
      );
    });
  });

  group('UbicacionesRed', () {
    late AdaptadorFalso servidor;
    late UbicacionesRed red;

    setUp(() {
      servidor = AdaptadorFalso();
      final api = ApiClient(
        baseUrl: 'http://api.prueba',
        tokenStore: TokenEnMemoria(),
        dio: Dio(BaseOptions(baseUrl: 'http://api.prueba'))
          ..httpClientAdapter = servidor,
      );
      red = UbicacionesRed(MarketplaceHttp(api));
    });

    test('pide el catálogo una sola vez', () async {
      servidor.responder(
        'GET',
        '/api/catalogos/ubicaciones',
        cuerpo: ubicacionesJson,
      );
      final a = await red.cargar();
      final b = await red.cargar();
      expect(a.nombreDepartamento('07'), 'Santa Cruz');
      expect(identical(a, b), isTrue);
      expect(servidor.de('GET', '/api/catalogos/ubicaciones'), hasLength(1));
    });

    test('si falla devuelve el catálogo vacío y lo reintenta', () async {
      servidor.sinRed = true;
      expect(await red.cargar(), same(CatalogoUbicaciones.vacio));
      servidor.sinRed = false;
      servidor.responder(
        'GET',
        '/api/catalogos/ubicaciones',
        cuerpo: ubicacionesJson,
      );
      expect((await red.cargar()).nombreProvincia('0702'), 'Warnes');
    });
  });
}
