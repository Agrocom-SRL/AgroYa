import 'package:agroya/nucleo/entorno/api_base_url.dart';
import 'package:agroya/nucleo/entorno/url_servidor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const relativa = '/api/personas/7/foto?expires=1&signature=a';

  test('una relativa se completa con la base de la API, una sola vez', () {
    final url = resolverUrlServidor(relativa);
    expect(url, '$apiBaseUrl$relativa');
    expect(resolverUrlServidor(url), url);
  });

  test('una base con barra final no deja doble barra', () {
    expect(
      resolverUrlServidor(relativa, base: 'https://api.ejemplo.test/'),
      'https://api.ejemplo.test$relativa',
    );
  });

  test('absolutas y assets quedan igual', () {
    for (final url in [
      'https://cdn.ejemplo.test/f.jpg?firma=a',
      'assets/imagenes/dron.jpg',
    ]) {
      expect(resolverUrlServidor(url), url);
    }
  });
}
