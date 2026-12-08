import 'package:flutter/services.dart';

import 'package:agroya/operador/negociacion/domain/sonido_alerta.dart';

/// Suena con el tono de alerta del sistema (sin audio propio ni dependencia
/// nueva) y vibra. El sistema lo calla con el modo silencio y lo regula con
/// el volumen de notificaciones; la notificación del canal «Solicitudes
/// nuevas» sigue dando su propio sonido con la app en segundo plano.
class SonidoAlertaSistema implements SonidoAlerta {
  const SonidoAlertaSistema();

  @override
  Future<void> sonar() async {
    try {
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.vibrate();
    } on Object {
      // Sin soporte de la plataforma la alerta visual sigue.
    }
  }
}
