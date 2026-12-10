// Etapa 1 de HU-62: `NotificadorLocalPlugin` mockeando el `MethodChannel`
// real del plugin (`dexterous.com/flutter/local_notifications`) — sin
// dispositivo ni emulador, mismo criterio que cualquier otro test de este
// repo (ADR 0005: testeable sin emulador). Se registra manualmente
// `AndroidFlutterLocalNotificationsPlugin` como implementación de
// plataforma porque en `flutter test` puro (sin widget pump) el registro
// automático de plugins no corre.

import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const canal = MethodChannel('dexterous.com/flutter/local_notifications');
  final llamadas = <MethodCall>[];

  setUp(() {
    llamadas.clear();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, (llamada) async {
          llamadas.add(llamada);
          switch (llamada.method) {
            case 'initialize':
              return true;
            case 'requestNotificationsPermission':
              return true;
            default:
              return null;
          }
        });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, null);
  });

  List<MethodCall> deMetodo(String metodo) => [
    for (final l in llamadas)
      if (l.method == metodo) l,
  ];

  final nCanales = CategoriaAviso.values.length + 1; // + el canal de omitidas

  test(
    'pedirPermiso inicializa el plugin y pide el permiso de Android',
    () async {
      final notificador = NotificadorLocalPlugin();

      final concedido = await notificador.pedirPermiso();

      expect(concedido, isTrue);
      expect(llamadas.map((l) => l.method).toList(), [
        'initialize',
        ...List.filled(
          CategoriaAviso.canalesAndroidViejos.length,
          'deleteNotificationChannel',
        ),
        ...List.filled(nCanales, 'createNotificationChannel'),
        'requestNotificationsPermission',
      ]);
    },
  );

  test(
    'mostrar inicializa el plugin una sola vez y muestra la notificación',
    () async {
      final notificador = NotificadorLocalPlugin();

      await notificador.mostrar(
        id: 7,
        titulo: 'Nueva orden sincronizada',
        cuerpo: 'Orden #3 — lote L-01',
      );
      await notificador.mostrar(
        id: 8,
        titulo: 'Otra orden',
        cuerpo: 'Otro detalle',
      );

      expect(deMetodo('initialize'), hasLength(1));
      expect(deMetodo('show'), hasLength(2));
      final primerShow = deMetodo('show').first;
      expect(primerShow.arguments['id'], 7);
      expect(primerShow.arguments['title'], 'Nueva orden sincronizada');
      expect(primerShow.arguments['body'], 'Orden #3 — lote L-01');
    },
  );

  test('iniciar borra los canales viejos y crea uno por categoría', () async {
    final notificador = NotificadorLocalPlugin();

    await notificador.iniciar();

    expect(deMetodo('deleteNotificationChannel').map((l) => l.arguments), [
      'nuevas_solicitudes',
      'ofertas',
      'mensajes',
    ]);
    final canales = [
      for (final l in deMetodo('createNotificationChannel'))
        (l.arguments as Map)['id'],
    ];
    expect(canales, [
      for (final c in CategoriaAviso.values) c.canalAndroid,
      canalAlarmaOmitida,
    ]);
    // Los ids viejos sin versión (salvo `cuenta`) ya no se crean.
    expect(canales, isNot(contains('nuevas_solicitudes')));
    expect(canales, isNot(contains('ofertas')));
    expect(canales, isNot(contains('mensajes')));
  });

  test(
    'el canal de solicitudes nuevas es de alarma, con su sonido largo',
    () async {
      await NotificadorLocalPlugin().iniciar();

      final alarma = deMetodo('createNotificationChannel')
          .map((l) => l.arguments as Map)
          .firstWhere((a) => a['id'] == 'nuevas_solicitudes_v2');
      expect(alarma['importance'], Importance.max.value);
      expect(alarma['audioAttributesUsage'], AudioAttributesUsage.alarm.value);
      expect(alarma['sound'], 'agroya_nueva_solicitud');
      expect(alarma['playSound'], isTrue);

      final mensajes = deMetodo('createNotificationChannel')
          .map((l) => l.arguments as Map)
          .firstWhere((a) => a['id'] == 'mensajes_v2');
      expect(mensajes['sound'], 'agroya_mensaje');
      expect(
        mensajes['audioAttributesUsage'],
        AudioAttributesUsage.notification.value,
      );
      expect(mensajes['importance'], Importance.high.value);

      final omitidas = deMetodo('createNotificationChannel')
          .map((l) => l.arguments as Map)
          .firstWhere((a) => a['id'] == canalAlarmaOmitida);
      expect(omitidas['playSound'], isFalse);
    },
  );

  test('cada app crea solo sus canales', () async {
    final notificador = NotificadorLocalPlugin(
      categorias: CategoriaAviso.deApp(operador: false),
    );

    await notificador.iniciar();

    final canales = [
      for (final l in deMetodo('createNotificationChannel'))
        (l.arguments as Map)['id'],
    ];
    expect(canales, isNot(contains('nuevas_solicitudes_v2')));
    expect(canales, isNot(contains(canalAlarmaOmitida)));
    expect(canales, isNot(contains('cambios_de_solicitud_v1')));
    expect(canales, containsAll(['ofertas_v2', 'mensajes_v2', 'cuenta']));
  });

  test('mostrar en una categoría usa su canal, y la alarma pide pantalla '
      'completa y lleva «Omitir»', () async {
    final notificador = NotificadorLocalPlugin();

    await notificador.mostrar(
      id: 7001,
      titulo: 'Nueva solicitud',
      cuerpo: '12 ha',
      categoria: CategoriaAviso.nuevasSolicitudes,
      carga: 'solicitud:5',
    );

    final show = deMetodo('show').single;
    expect(show.arguments['payload'], 'solicitud:5');
    final android = show.arguments['platformSpecifics'] as Map;
    expect(android['channelId'], 'nuevas_solicitudes_v2');
    expect(android['fullScreenIntent'], isTrue);
    expect(android['category'], AndroidNotificationCategory.alarm.name);
    expect(android['timeoutAfter'], 60000);
    final acciones = android['actions'] as List;
    expect((acciones.single as Map)['id'], accionOmitirAlarma);
  });

  test(
    'omitir cancela (corta el sonido) y deja la notificación muda',
    () async {
      final escuchadas = <int>[];
      final notificador = NotificadorLocalPlugin();
      notificador.omisiones.listen(escuchadas.add);

      await notificador.omitir(7001, carga: 'solicitud:5');
      await Future<void>.delayed(Duration.zero);

      final metodos = llamadas.map((l) => l.method).toList();
      expect(metodos.indexOf('cancel'), lessThan(metodos.indexOf('show')));
      final show = deMetodo('show').single;
      expect(show.arguments['id'], 7001);
      expect(show.arguments['payload'], 'solicitud:5');
      final android = show.arguments['platformSpecifics'] as Map;
      expect(android['channelId'], canalAlarmaOmitida);
      expect(android['playSound'], isFalse);
      expect(android['fullScreenIntent'], isNot(true));
      expect(escuchadas, [7001]);
    },
  );
}
