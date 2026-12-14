import 'dart:async';

import 'package:agroya/nucleo/auth/cuenta/data/autocompletado_codigo_canal.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/autocompletado_codigo.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const canal = MethodChannel(AutocompletadoCodigoCanal.nombreCanal);
  final mensajero =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<String> llamadas;

  setUp(() {
    llamadas = [];
    mensajero.setMockMethodCallHandler(canal, (llamada) async {
      llamadas.add(llamada.method);
      return null;
    });
  });

  tearDown(() => mensajero.setMockMethodCallHandler(canal, null));

  Future<void> desdePlataforma(Object? codigo) =>
      mensajero.handlePlatformMessage(
        canal.name,
        canal.codec.encodeMethodCall(MethodCall('codigoRecibido', codigo)),
        (_) {},
      );

  test('nombre del canal fijo', () {
    expect(
      AutocompletadoCodigoCanal.nombreCanal,
      'com.agrocom.agroya/whatsapp_codigo',
    );
  });

  test('iniciar invoca el método iniciar', () async {
    await AutocompletadoCodigoCanal().iniciar();
    expect(llamadas, ['iniciar']);
  });

  test('emite un código de 6 dígitos y descarta los malformados', () async {
    final auto = AutocompletadoCodigoCanal();
    final recibidos = <String>[];
    auto.codigos.listen(recibidos.add);
    await auto.iniciar();

    await desdePlataforma('123456');
    await desdePlataforma('12345');
    await desdePlataforma('1234567');
    await desdePlataforma('12a456');
    await desdePlataforma(' 123456');
    await desdePlataforma(123456);
    await desdePlataforma(null);
    await Future<void>.delayed(Duration.zero);

    expect(recibidos, ['123456']);
    await auto.detener();
  });

  test('sin plugin no lanza', () async {
    mensajero.setMockMethodCallHandler(canal, null);
    final auto = AutocompletadoCodigoCanal();
    await auto.iniciar();
    await auto.detener();
  });

  test('un PlatformException se traga', () async {
    mensajero.setMockMethodCallHandler(
      canal,
      (_) async => throw PlatformException(code: 'x'),
    );
    final auto = AutocompletadoCodigoCanal();
    await auto.iniciar();
    await auto.detener();
  });

  test('detener invoca el método y cierra el flujo', () async {
    final auto = AutocompletadoCodigoCanal();
    final cerrado = Completer<void>();
    auto.codigos.listen((_) {}, onDone: cerrado.complete);
    await auto.iniciar();
    await auto.detener();
    await cerrado.future.timeout(const Duration(seconds: 2));
    expect(llamadas, ['iniciar', 'detener']);
  });

  test('el nulo no hace nada y su flujo está vacío', () async {
    const nulo = AutocompletadoCodigoNulo();
    await nulo.iniciar();
    await nulo.detener();
    expect(await nulo.codigos.toList(), isEmpty);
  });
}
