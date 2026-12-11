// El toque de una notificación: el plugin registra su callback (sin él, tocar
// la notificación no hacía nada), la carga `tipo:id` se lee bien y la
// escucha la entrega a la navegación con la app abierta, en segundo plano o
// lanzada desde la notificación.

import 'dart:async';

import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/notificaciones/presentation/escucha_toques_notificacion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

class _ControlFalso implements ControlNotificaciones {
  final _toques = StreamController<String>.broadcast();
  String? lanzamiento;
  int iniciadas = 0;

  @override
  Stream<String> get toques => _toques.stream;

  void tocar(String carga) => _toques.add(carga);

  @override
  Future<void> iniciar() async => iniciadas++;

  @override
  Future<String?> cargaDeLanzamiento() async => lanzamiento;

  @override
  Future<void> cancelar(int id) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DestinoAviso', () {
    test('lee tipo e id de la carga', () {
      expect(
        DestinoAviso.deCarga('solicitud:42'),
        const DestinoAviso('solicitud', 42),
      );
      expect(DestinoAviso.deCarga('ticket:7'), const DestinoAviso('ticket', 7));
      expect(const DestinoAviso('oferta', 3).carga, 'oferta:3');
    });

    test('una carga rota no es un destino', () {
      expect(DestinoAviso.deCarga(null), isNull);
      expect(DestinoAviso.deCarga(''), isNull);
      expect(DestinoAviso.deCarga('solicitud'), isNull);
      expect(DestinoAviso.deCarga('solicitud:abc'), isNull);
      expect(DestinoAviso.deCarga(':5'), isNull);
    });
  });

  group('NotificadorLocalPlugin', () {
    const canal = MethodChannel('dexterous.com/flutter/local_notifications');
    late Map<String, Object?>? lanzamiento;
    final llamadas = <String>[];

    setUp(() {
      llamadas.clear();
      lanzamiento = null;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (llamada) async {
            llamadas.add(llamada.method);
            return switch (llamada.method) {
              'initialize' => true,
              'getNotificationAppLaunchDetails' => lanzamiento,
              _ => null,
            };
          });
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, null);
    });

    Future<void> tocarDesdeElSistema(String? carga) async {
      const codec = StandardMethodCodec();
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            canal.name,
            codec.encodeMethodCall(
              MethodCall('didReceiveNotificationResponse', {
                'notificationId': 1,
                'actionId': null,
                'input': null,
                'payload': carga,
                'notificationResponseType': 0,
              }),
            ),
            (_) {},
          );
    }

    test('el toque llega por toques con su carga', () async {
      final notificador = NotificadorLocalPlugin();
      await notificador.iniciar();
      final recibidas = <String>[];
      final sub = notificador.toques.listen(recibidas.add);

      await tocarDesdeElSistema('solicitud:42');
      await tocarDesdeElSistema('ticket:9');
      await tocarDesdeElSistema(null);
      await pumpEventQueue();

      expect(recibidas, ['solicitud:42', 'ticket:9']);
      await sub.cancel();
    });

    test('iniciar registra el plugin una sola vez', () async {
      final notificador = NotificadorLocalPlugin();
      await notificador.iniciar();
      await notificador.iniciar();
      expect(llamadas.where((m) => m == 'initialize'), hasLength(1));
    });

    test(
      'la app lanzada desde la notificación entrega su carga una vez',
      () async {
        lanzamiento = {
          'notificationLaunchedApp': true,
          'notificationResponse': {
            'notificationId': 5,
            'actionId': null,
            'input': null,
            'notificationResponseType': 0,
            'payload': 'solicitud:77',
          },
        };
        final notificador = NotificadorLocalPlugin();

        expect(await notificador.cargaDeLanzamiento(), 'solicitud:77');
        expect(await notificador.cargaDeLanzamiento(), isNull);
      },
    );

    test('lanzada desde el ícono no hay carga', () async {
      lanzamiento = {'notificationLaunchedApp': false};
      final notificador = NotificadorLocalPlugin();
      expect(await notificador.cargaDeLanzamiento(), isNull);
    });

    test('cancelar retira la notificación por su id', () async {
      final notificador = NotificadorLocalPlugin();
      await notificador.cancelar(7001);
      expect(llamadas, contains('cancel'));
    });
  });

  group('EscuchaToquesNotificacion', () {
    late _ControlFalso control;
    late List<DestinoAviso> abiertos;

    setUp(() {
      control = _ControlFalso();
      abiertos = [];
    });

    Future<void> montar(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        home: EscuchaToquesNotificacion(
          control: control,
          alTocar: abiertos.add,
          child: const Text('inicio'),
        ),
      ),
    );

    testWidgets('con la app abierta, cada tipo de carga abre su destino', (
      tester,
    ) async {
      await montar(tester);
      expect(control.iniciadas, 1);

      control.tocar('solicitud:12'); // solicitud nueva
      control.tocar('oferta:30'); // aviso de la bandeja
      control.tocar('ticket:5'); // soporte
      await tester.pump();

      expect(abiertos, const [
        DestinoAviso('solicitud', 12),
        DestinoAviso('oferta', 30),
        DestinoAviso('ticket', 5),
      ]);
    });

    testWidgets('lanzada desde la notificación abre su destino al montarse', (
      tester,
    ) async {
      control.lanzamiento = 'ticket:5';
      await montar(tester);
      await tester.pump();

      expect(abiertos, const [DestinoAviso('ticket', 5)]);
    });

    testWidgets('una carga rota se ignora', (tester) async {
      await montar(tester);
      control.tocar('basura');
      await tester.pump();
      expect(abiertos, isEmpty);
    });

    testWidgets('al desmontarse deja de escuchar', (tester) async {
      await montar(tester);
      await tester.pumpWidget(const MaterialApp(home: Text('fuera')));
      control.tocar('solicitud:1');
      await tester.pump();
      expect(abiertos, isEmpty);
    });

    testWidgets('sin control no hace nada', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EscuchaToquesNotificacion(
            control: null,
            alTocar: abiertos.add,
            child: const Text('inicio'),
          ),
        ),
      );
      expect(find.text('inicio'), findsOneWidget);
    });
  });
}
