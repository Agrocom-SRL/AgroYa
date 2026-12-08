// Las variables de cada app se pasan a la prueba con `--dart-define`; sin
// ellas (como corre el CI) se comprueba que ninguna app queda configurada.
import 'package:agroya/nucleo/entorno/config_firebase.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_token_push.dart';
import 'package:agroya/nucleo/notificaciones/push/fuente_token_push_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

ConfigFirebase _config({
  String apiKey = 'clave',
  String appId = '1:1:android:abc',
  String messagingSenderId = '1',
  String projectId = 'proyecto',
}) => ConfigFirebase(
  apiKey: apiKey,
  appId: appId,
  messagingSenderId: messagingSenderId,
  projectId: projectId,
);

void main() {
  test('cada app toma su propio appId y comparte el resto', () {
    expect(
      ConfigFirebase.cliente.appId,
      const String.fromEnvironment('FIREBASE_APP_ID_CLIENTE'),
    );
    expect(
      ConfigFirebase.operador.appId,
      const String.fromEnvironment('FIREBASE_APP_ID_OPERADOR'),
    );
    expect(ConfigFirebase.cliente.apiKey, ConfigFirebase.operador.apiKey);
    expect(
      ConfigFirebase.cliente.messagingSenderId,
      ConfigFirebase.operador.messagingSenderId,
    );
    expect(ConfigFirebase.cliente.projectId, ConfigFirebase.operador.projectId);
  });

  test('sin variables de entorno ninguna app queda configurada', () {
    // Solo vale cuando la prueba corre sin `--dart-define` de Firebase.
    const hayClave = bool.hasEnvironment('FIREBASE_API_KEY');
    if (hayClave) return;
    expect(ConfigFirebase.cliente.configurado, isFalse);
    expect(ConfigFirebase.operador.configurado, isFalse);
  });

  test('con los cuatro valores queda configurado', () {
    expect(_config().configurado, isTrue);
  });

  test('el appId de una app no configura a la otra', () {
    final cliente = _config(appId: '1:1:android:cliente');
    final operador = _config(appId: '');

    expect(cliente.configurado, isTrue);
    expect(operador.configurado, isFalse);
  });

  test('la falta de cualquiera de los valores deja sin configurar', () {
    expect(_config(apiKey: '').configurado, isFalse);
    expect(_config(appId: '').configurado, isFalse);
    expect(_config(messagingSenderId: '').configurado, isFalse);
    expect(_config(projectId: '').configurado, isFalse);
  });

  test('sin configuración la fuente del token es la nula', () {
    expect(
      FuenteTokenPushFirebase.segun(_config(appId: '')),
      isA<FuenteTokenPushNula>(),
    );
    expect(
      FuenteTokenPushFirebase.segun(_config()),
      isA<FuenteTokenPushFirebase>(),
    );
  });
}
