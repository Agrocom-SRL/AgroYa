import 'package:firebase_messaging/firebase_messaging.dart';

import '../../entorno/config_firebase.dart';
import '../domain/alarma_de_datos.dart';
import '../domain/fuente_de_push.dart';
import '../notificador_local.dart';
import 'inicio_firebase.dart';

/// Mensaje de datos con la app en segundo plano o cerrada (corre en un aislado
/// propio): solo la alarma de nueva solicitud en modo «solo datos» arma su
/// notificación; el resto lo muestra el sistema.
@pragma('vm:entry-point')
Future<void> alarmaEnSegundoPlano(RemoteMessage mensaje) async {
  final push = MensajePush.deDatos(mensaje.data);
  if (push == null) return;
  await mostrarAlarmaDeDatos(
    push,
    NotificadorLocalPlugin(),
    conNotificacionDelSistema: mensaje.notification != null,
  );
}

/// Push desde Firebase Messaging: primer plano, toque en segundo plano y
/// lanzamiento desde el push. Comparte el inicio de Firebase con el token.
class FuenteDePushFirebase implements FuenteDePush {
  FuenteDePushFirebase(this._inicio);

  /// La fuente que corresponde a [config]: Firebase si está completa, nula si
  /// falta algún valor (y bajo `flutter test`).
  static FuenteDePush segun(ConfigFirebase config) => config.configurado
      ? FuenteDePushFirebase(InicioFirebase.de(config))
      : const FuenteDePushNula();

  final InicioFirebase _inicio;

  static MensajePush? _leer(RemoteMessage m) => MensajePush.deDatos(m.data);

  @override
  Future<void> preparar() async {
    await _inicio.asegurar();
    FirebaseMessaging.onBackgroundMessage(alarmaEnSegundoPlano);
    // El push con la app abierta no lleva banner del sistema: la app lo
    // presenta una sola vez desde la bandeja.
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: false,
          badge: false,
          sound: false,
        );
  }

  @override
  Stream<MensajePush> get enPrimerPlano async* {
    await _inicio.asegurar();
    yield* FirebaseMessaging.onMessage
        .map(_leer)
        .where((m) => m != null)
        .cast<MensajePush>();
  }

  @override
  Stream<MensajePush> get alAbrir async* {
    await _inicio.asegurar();
    yield* FirebaseMessaging.onMessageOpenedApp
        .map(_leer)
        .where((m) => m != null)
        .cast<MensajePush>();
  }

  @override
  Future<MensajePush?> inicial() async {
    await _inicio.asegurar();
    final m = await FirebaseMessaging.instance.getInitialMessage();
    return m == null ? null : _leer(m);
  }
}
