import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/app_localizations_es.dart';
import 'domain/canal_aviso.dart';
import 'domain/textos_canal.dart';

/// Notificaciones locales generadas por reglas que corren en el dispositivo
/// (HU-62) — sin servidor push ni FCM. Abstracta para poder fakear en tests
/// sin canal de plataforma real, mismo patrón que `nucleo/auth`.
abstract class NotificadorLocal {
  /// Pide el permiso de notificaciones al sistema operativo (Android 13+,
  /// `POST_NOTIFICATIONS` en runtime). Devuelve si quedó concedido.
  Future<bool> pedirPermiso();

  /// Muestra una notificación en el [canal] indicado (canal de Android y
  /// categoría de iOS propios). [carga] dice qué abrir al tocarla
  /// (`recurso_tipo:recurso_id`).
  Future<void> mostrar({
    required int id,
    required String titulo,
    required String cuerpo,
    CanalAviso canal = CanalAviso.cuenta,
    String? carga,
  });
}

/// Lo que hace falta para atender el toque de una notificación y para retirar
/// una. Aparte de [NotificadorLocal] para que las pruebas que solo muestran
/// avisos no tengan que implementarlo.
abstract interface class ControlNotificaciones {
  /// Registra el plugin y su callback de toques. Es idempotente y debe
  /// llamarse al montar la navegación: sin el callback, tocar una
  /// notificación no hace nada.
  Future<void> iniciar();

  /// Cargas (`tipo:id`) de las notificaciones que el usuario toca con la app
  /// abierta o en segundo plano.
  Stream<String> get toques;

  /// Carga de la notificación que lanzó la app desde cerrada; se entrega una
  /// sola vez por proceso.
  Future<String?> cargaDeLanzamiento();

  /// Retira una notificación ya mostrada.
  Future<void> cancelar(int id);
}

/// Envuelve `FlutterLocalNotificationsPlugin`. Cada [CanalAviso] tiene su
/// canal de Android (que el sistema deja silenciar por separado) y su
/// categoría de iOS. Funciona igual con Firebase apagado: las notificaciones
/// salen de la bandeja del servidor y no de un push.
///
/// Los canales de Android de [canales] se crean al iniciar, no al primer
/// aviso: el push que llega con la app en segundo plano trae su `channel_id`
/// y el sistema lo muestra en ese canal solo si ya existe (si no, cae en el
/// canal genérico de Firebase). Cada app pasa los suyos: el cliente no tiene
/// el de solicitudes nuevas.
class NotificadorLocalPlugin
    implements NotificadorLocal, ControlNotificaciones {
  NotificadorLocalPlugin({
    FlutterLocalNotificationsPlugin? plugin,
    Iterable<CanalAviso> canales = CanalAviso.values,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _canales = List.unmodifiable(canales);

  final FlutterLocalNotificationsPlugin _plugin;
  final List<CanalAviso> _canales;

  bool _inicializado = false;
  bool _lanzamientoEntregado = false;
  final _toques = StreamController<String>.broadcast();

  @override
  Stream<String> get toques => _toques.stream;

  @override
  Future<void> iniciar() => _asegurarInicializado();

  @override
  Future<String?> cargaDeLanzamiento() async {
    await _asegurarInicializado();
    if (_lanzamientoEntregado) return null;
    _lanzamientoEntregado = true;
    final detalles = await _plugin.getNotificationAppLaunchDetails();
    if (detalles == null || !detalles.didNotificationLaunchApp) return null;
    return detalles.notificationResponse?.payload;
  }

  @override
  Future<void> cancelar(int id) async {
    await _asegurarInicializado();
    await _plugin.cancel(id: id);
  }

  Future<void> _asegurarInicializado() async {
    if (_inicializado) return;
    final configuracion = InitializationSettings(
      android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
      // El permiso se pide en contexto (con su explicación), no al iniciar.
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: [
          for (final c in CanalAviso.values)
            DarwinNotificationCategory(c.codigo),
        ],
      ),
    );
    // Marca antes de esperar: dos llamadas seguidas no registran dos veces.
    _inicializado = true;
    await _plugin.initialize(
      settings: configuracion,
      // Sin este callback el toque en la notificación no llega a la app.
      onDidReceiveNotificationResponse: (respuesta) {
        final carga = respuesta.payload;
        if (carga != null && carga.isNotEmpty) _toques.add(carga);
      },
    );
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    final textos = AppLocalizationsEs();
    for (final canal in _canales) {
      // Crear un canal que ya existe solo actualiza su nombre y descripción:
      // la importancia y el sonido que eligió la persona se respetan.
      await android.createNotificationChannel(_canalAndroid(canal, textos));
    }
  }

  static Importance _importancia(CanalAviso canal) => switch (canal.nivel) {
    NivelAviso.alto => Importance.high,
    NivelAviso.medio => Importance.defaultImportance,
  };

  static AndroidNotificationChannel _canalAndroid(
    CanalAviso canal,
    AppLocalizationsEs textos,
  ) => AndroidNotificationChannel(
    canal.codigo,
    canal.nombre(textos),
    description: canal.descripcion(textos),
    importance: _importancia(canal),
    playSound: true,
    enableVibration: canal.nivel == NivelAviso.alto,
  );

  @override
  Future<bool> pedirPermiso() async {
    await _asegurarInicializado();
    final concedido = await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    return concedido ?? false;
  }

  @override
  Future<void> mostrar({
    required int id,
    required String titulo,
    required String cuerpo,
    CanalAviso canal = CanalAviso.cuenta,
    String? carga,
  }) async {
    await _asegurarInicializado();
    final textos = AppLocalizationsEs();
    final detalles = NotificationDetails(
      android: AndroidNotificationDetails(
        canal.codigo,
        canal.nombre(textos),
        channelDescription: canal.descripcion(textos),
        importance: _importancia(canal),
        priority: switch (canal.nivel) {
          NivelAviso.alto => Priority.high,
          NivelAviso.medio => Priority.defaultPriority,
        },
        groupKey: canal.codigo,
        // Sonido por defecto del canal; el canal alto además vibra.
        playSound: true,
        enableVibration: canal.nivel == NivelAviso.alto,
      ),
      iOS: DarwinNotificationDetails(
        categoryIdentifier: canal.codigo,
        threadIdentifier: canal.codigo,
        interruptionLevel: switch (canal.nivel) {
          NivelAviso.alto => InterruptionLevel.active,
          NivelAviso.medio => InterruptionLevel.active,
        },
      ),
    );
    await _plugin.show(
      id: id,
      title: titulo,
      body: cuerpo,
      notificationDetails: detalles,
      payload: carga,
    );
  }
}
