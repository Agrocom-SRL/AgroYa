// El modo falso de Firebase (ADR 0050) solo vale en desarrollo, contra una API
// local en texto plano: producción y staging lo ignoran aunque se pida.

import 'package:agroya/nucleo/entorno/firebase_auth_falso.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('se usa solo si se pide, fuera de release y contra la API local', () {
    expect(
      usarFirebaseAuthFalso(
        pedido: true,
        release: false,
        apiBase: 'http://localhost:8000',
      ),
      isTrue,
    );
  });

  test('producción lo ignora aunque el archivo lo pida', () {
    expect(
      usarFirebaseAuthFalso(
        pedido: true,
        release: true,
        apiBase: 'https://app.agroya.com.bo',
      ),
      isFalse,
    );
    expect(
      usarFirebaseAuthFalso(
        pedido: true,
        release: true,
        apiBase: 'http://localhost:8000',
      ),
      isFalse,
    );
    expect(
      usarFirebaseAuthFalso(
        pedido: true,
        release: false,
        apiBase: 'https://app.agroya.com.bo',
      ),
      isFalse,
    );
  });

  test('sin pedirlo no se usa', () {
    expect(
      usarFirebaseAuthFalso(
        pedido: false,
        release: false,
        apiBase: 'http://localhost:8000',
      ),
      isFalse,
    );
  });

  test('este build de pruebas no lo activa', () {
    expect(firebaseAuthFalso, isFalse);
  });
}
