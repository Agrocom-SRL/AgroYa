import 'package:audioplayers/audioplayers.dart';

import '../domain/sonido_de_mensajes.dart';

/// Reproduce `agroya_mensaje` con `audioplayers`. Respeta el modo silencio y
/// no corta la música ni toma el foco de audio de forma exclusiva.
class SonidoDeAvisoAudio implements SonidoDeAviso {
  SonidoDeAvisoAudio();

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
  Future<void> sonarMensaje() async {
    try {
      final reproductor = _reproductor ??= AudioPlayer();
      await reproductor.setAudioContext(_contexto);
      await reproductor.stop();
      await reproductor.play(AssetSource('sonidos/agroya_mensaje.wav'));
    } on Object {
      // Sin audio no pasa nada: la notificación y la campana siguen.
    }
  }
}
