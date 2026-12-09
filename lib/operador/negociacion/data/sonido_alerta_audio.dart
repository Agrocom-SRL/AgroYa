import 'package:audioplayers/audioplayers.dart';

import 'package:agroya/operador/negociacion/domain/sonido_alerta.dart';

/// Reproduce el tono propio de «Nueva solicitud». Respeta el modo silencio y
/// no corta la música ni toma el foco de audio de forma exclusiva.
class SonidoAlertaAudio implements SonidoAlerta {
  SonidoAlertaAudio();

  AudioPlayer? _reproductor;

  static final AudioContext _contexto = AudioContext(
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
      options: const {},
    ),
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.notification,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  @override
  Future<void> sonar() async {
    try {
      final reproductor = _reproductor ??= AudioPlayer();
      await reproductor.setAudioContext(_contexto);
      await reproductor.setPlayerMode(PlayerMode.lowLatency);
      await reproductor.stop();
      await reproductor.play(AssetSource('sonidos/alerta_solicitud.wav'));
    } on Object {
      // Sin audio la alerta visual sigue.
    }
  }
}
