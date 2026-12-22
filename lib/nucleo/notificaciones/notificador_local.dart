import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/app_localizations_es.dart';
import 'domain/canal_aviso.dart';
import 'domain/categoria_aviso.dart';
import 'domain/textos_canal.dart';

/// Notificaciones locales generadas por reglas que corren en el dispositivo
/// (HU-62) — sin servidor push ni FCM. Abstracta para poder fakear en tests
/// sin canal de plataforma real, mismo patrón que `nucleo/auth`.
abstract class NotificadorLocal {
  /// Pide el permiso de notificaciones al sistema operativo (Android 13+,
  /// `POST_NOTIFICATIONS` en runtime). Devuelve si quedó concedido.
  Future<bool> pedirPermiso();

  /// Muestra una notificación en la [categoria] indicada (su canal de
  /// Android, su sonido y su categoría de iOS); sin ella se usa la categoría
  /// por defecto del [canal] viejo. [carga] dice qué abrir al tocarla
  /// (`recurso_tipo:recurso_id`). Una categoría de alarma suena en bucle y
  /// pide pantalla completa; con [silencioso] se muestra sin sonido ni
  /// vibración (el aviso ya sonó por otro lado); con [vibrar] en falso suena
  /// pero no vibra (la vibración de la cuenta apagada). La alarma vibra
  /// siempre.
  Future<void> mostrar({
    required int id,
    required String titulo,
    required String cuerpo,
    CanalAviso canal = CanalAviso.cuenta,
    CategoriaAviso? categoria,
    String? carga,
    bool silencioso = false,
    bool vibrar = true,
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

/// La alarma de nueva solicitud: sonido repetido hasta que el operador actúa
/// (con tope) y el botón «Omitir».
abstract interface class ControlAlarma {
  /// Ids de las alarmas que el operador omitió con el botón de la
  /// notificación; la pantalla de alarma se cierra con ellas.
  Stream<int> get omisiones;

  /// Detiene el sonido de la alarma [id] y deja su notificación en la
  /// bandeja del sistema, sin sonido. [carga] es lo que abre al tocarla.
  Future<void> omitir(int id, {String? carga});
}

/// Id de la acción «Omitir» de la notificación de alarma.
const accionOmitirAlarma = 'omitir_alarma';

/// Canal sin sonido donde queda la alarma omitida: Android no deja cambiar el
/// sonido de una notificación ya publicada en un canal que suena.
const canalAlarmaOmitida = 'nuevas_solicitudes_omitida_v1';

/// Tope del sonido repetido de la alarma.
const topeSonidoAlarma = Duration(seconds: 60);

/// Cómo se arman los detalles de una notificación por categoría. Aparte del
/// plugin para poder comprobarlos sin canal de plataforma.
abstract final class DetallesDeAviso {
  static Importance importancia(CategoriaAviso c) => switch (c.importancia) {
    ImportanciaAviso.maxima => Importance.max,
    ImportanciaAviso.alta => Importance.high,
    ImportanciaAviso.normal => Importance.defaultImportance,
  };

  static AndroidNotificationSound? sonido(CategoriaAviso c) =>
      c.sonido == null ? null : RawResourceAndroidNotificationSound(c.sonido);

  static bool vibra(CategoriaAviso c) =>
      c.importancia != ImportanciaAviso.normal;

  /// El canal de Android de [c], con su sonido y, si es alarma, atributos de
  /// uso «alarma» (suena aunque el volumen de notificaciones esté bajo).
  static AndroidNotificationChannel canal(
    CategoriaAviso c,
    AppLocalizationsEs textos,
  ) => AndroidNotificationChannel(
    c.canalAndroid,
    c.nombre(textos),
    description: c.descripcion(textos),
    importance: importancia(c),
    playSound: true,
    sound: sonido(c),
    enableVibration: vibra(c),
    audioAttributesUsage: c.alarma
        ? AudioAttributesUsage.alarm
        : AudioAttributesUsage.notification,
  );

  /// El canal sin sonido de las alarmas omitidas.
  static AndroidNotificationChannel canalOmitidas(AppLocalizationsEs textos) =>
      AndroidNotificationChannel(
        canalAlarmaOmitida,
        textos.avisosCanalOmitidasNombre,
        description: textos.avisosCanalOmitidasDetalle,
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
      );

  static AndroidNotificationDetails android(
    CategoriaAviso c,
    AppLocalizationsEs textos, {
    bool silencioso = false,
    bool vibrar = true,
  }) {
    if (silencioso && c.alarma) {
      // La alarma omitida: el mismo aviso, en el canal mudo y sin acciones.
      return AndroidNotificationDetails(
        canalAlarmaOmitida,
        textos.avisosCanalOmitidasNombre,
        channelDescription: textos.avisosCanalOmitidasDetalle,
        importance: Importance.low,
        priority: Priority.low,
        playSound: false,
        enableVibration: false,
        silent: true,
        onlyAlertOnce: true,
        groupKey: c.id,
      );
    }
    final base = canal(c, textos);
    return AndroidNotificationDetails(
      base.id,
      base.name,
      channelDescription: base.description,
      importance: base.importance,
      priority: switch (c.importancia) {
        ImportanciaAviso.maxima => Priority.max,
        ImportanciaAviso.alta => Priority.high,
        ImportanciaAviso.normal => Priority.defaultPriority,
      },
      groupKey: c.id,
      playSound: !silencioso,
      sound: base.sound,
      enableVibration:
          !silencioso && (vibrar || c.alarma) && base.enableVibration,
      silent: silencioso,
      audioAttributesUsage: base.audioAttributesUsage,
      category: c.alarma && !silencioso
          ? AndroidNotificationCategory.alarm
          : null,
      fullScreenIntent: c.alarma && !silencioso,
      visibility: c.alarma ? NotificationVisibility.public : null,
      // FLAG_INSISTENT repite el sonido hasta que se atiende la notificación
      // (o pasa el tope): el audio de la alarma es un bucle de 29,5 s.
      additionalFlags: c.alarma && !silencioso
          ? Int32List.fromList(const [4])
          : null,
      timeoutAfter: c.alarma && !silencioso
          ? topeSonidoAlarma.inMilliseconds
          : null,
      actions: c.alarma && !silencioso
          ? [
              AndroidNotificationAction(
                accionOmitirAlarma,
                textos.avisosAlarmaOmitirAccion,
                showsUserInterface: false,
                cancelNotification: false,
              ),
            ]
          : null,
    );
  }

  static DarwinNotificationDetails ios(
    CategoriaAviso c, {
    bool silencioso = false,
  }) => DarwinNotificationDetails(
    categoryIdentifier: c.id,
    threadIdentifier: c.id,
    presentSound: !silencioso,
    sound: silencioso ? null : c.sonidoIos,
    // La alarma atraviesa el modo de concentración (time-sensitive); no es
    // una alerta crítica, que exige un permiso especial de Apple.
    interruptionLevel: c.alarma && !silencioso
        ? InterruptionLevel.timeSensitive
        : InterruptionLevel.active,
  );

  /// Categoría por defecto de una familia vieja de avisos.
  static CategoriaAviso deCanal(CanalAviso canal) => switch (canal) {
    CanalAviso.nuevasSolicitudes => CategoriaAviso.nuevasSolicitudes,
    CanalAviso.ofertas => CategoriaAviso.ofertasRecibidas,
    CanalAviso.mensajes => CategoriaAviso.mensajes,
    CanalAviso.cuenta => CategoriaAviso.cuenta,
  };
}

/// Respuesta a una acción de la notificación con la app en segundo plano o
/// cerrada (corre en un aislado propio, por eso es una función de nivel
/// superior marcada como punto de entrada).
@pragma('vm:entry-point')
void alResponderEnSegundoPlano(NotificationResponse respuesta) {
  if (respuesta.actionId != accionOmitirAlarma) return;
  final id = respuesta.id;
  if (id == null) return;
  unawaited(NotificadorLocalPlugin().omitir(id, carga: respuesta.payload));
}

/// Envuelve `FlutterLocalNotificationsPlugin`. Cada [CategoriaAviso] tiene su
/// canal de Android (que el sistema deja silenciar por separado, con su
/// sonido) y su categoría de iOS. Funciona igual con Firebase apagado: las
/// notificaciones salen de la bandeja del servidor y no de un push.
///
/// Los canales de Android de [categorias] se crean al iniciar, no al primer
/// aviso: el push que llega con la app en segundo plano trae su `channel_id`
/// y el sistema lo muestra en ese canal solo si ya existe (si no, cae en el
/// canal genérico de Firebase). Cada app pasa los suyos: el cliente no tiene
/// el de solicitudes nuevas. Al iniciar también se borran los canales viejos
/// sin versión.
class NotificadorLocalPlugin
    implements NotificadorLocal, ControlNotificaciones, ControlAlarma {
  NotificadorLocalPlugin({
    FlutterLocalNotificationsPlugin? plugin,
    Iterable<CategoriaAviso> categorias = CategoriaAviso.values,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _categorias = List.unmodifiable(categorias);

  final FlutterLocalNotificationsPlugin _plugin;
  final List<CategoriaAviso> _categorias;

  bool _inicializado = false;
  bool _lanzamientoEntregado = false;
  final _toques = StreamController<String>.broadcast();
  final _omisiones = StreamController<int>.broadcast();

  @override
  Stream<String> get toques => _toques.stream;

  @override
  Stream<int> get omisiones => _omisiones.stream;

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

  @override
  Future<void> omitir(int id, {String? carga}) async {
    await _asegurarInicializado();
    String? titulo;
    String? cuerpo;
    try {
      final activas = await _plugin.getActiveNotifications();
      for (final a in activas) {
        if (a.id == id) {
          titulo = a.title;
          cuerpo = a.body;
        }
      }
    } on Object {
      // Sin poder leerla se deja el texto genérico.
    }
    // Cancelar es lo que corta el sonido repetido; después se vuelve a
    // publicar la misma notificación, muda, para que se pueda ver luego.
    await _plugin.cancel(id: id);
    final textos = AppLocalizationsEs();
    await _plugin.show(
      id: id,
      title: titulo ?? CategoriaAviso.nuevasSolicitudes.nombre(textos),
      body: cuerpo,
      notificationDetails: NotificationDetails(
        android: DetallesDeAviso.android(
          CategoriaAviso.nuevasSolicitudes,
          textos,
          silencioso: true,
        ),
      ),
      payload: carga,
    );
    if (!_omisiones.isClosed) _omisiones.add(id);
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
          for (final c in CategoriaAviso.values)
            DarwinNotificationCategory(c.id),
        ],
      ),
    );
    // Marca antes de esperar: dos llamadas seguidas no registran dos veces.
    _inicializado = true;
    await _plugin.initialize(
      settings: configuracion,
      // Sin este callback el toque en la notificación no llega a la app.
      onDidReceiveNotificationResponse: (respuesta) {
        if (respuesta.actionId == accionOmitirAlarma) {
          final id = respuesta.id;
          if (id != null) {
            unawaited(omitir(id, carga: respuesta.payload));
          }
          return;
        }
        final carga = respuesta.payload;
        if (carga != null && carga.isNotEmpty) _toques.add(carga);
      },
      onDidReceiveBackgroundNotificationResponse: alResponderEnSegundoPlano,
    );
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    final textos = AppLocalizationsEs();
    for (final viejo in CategoriaAviso.canalesAndroidViejos) {
      await android.deleteNotificationChannel(channelId: viejo);
    }
    for (final categoria in _categorias) {
      // Crear un canal que ya existe solo actualiza su nombre y descripción:
      // la importancia y el sonido que eligió la persona se respetan.
      await android.createNotificationChannel(
        DetallesDeAviso.canal(categoria, textos),
      );
    }
    if (_categorias.contains(CategoriaAviso.nuevasSolicitudes)) {
      await android.createNotificationChannel(
        DetallesDeAviso.canalOmitidas(textos),
      );
    }
  }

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
    CategoriaAviso? categoria,
    String? carga,
    bool silencioso = false,
    bool vibrar = true,
  }) async {
    await _asegurarInicializado();
    final c = categoria ?? DetallesDeAviso.deCanal(canal);
    final textos = AppLocalizationsEs();
    await _plugin.show(
      id: id,
      title: titulo,
      body: cuerpo,
      notificationDetails: NotificationDetails(
        android: DetallesDeAviso.android(
          c,
          textos,
          silencioso: silencioso,
          vibrar: vibrar,
        ),
        iOS: DetallesDeAviso.ios(c, silencioso: silencioso),
      ),
      payload: carga,
    );
  }
}
