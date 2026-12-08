import 'dart:async';

import 'package:flutter/foundation.dart';

/// Un push del servidor, reducido a lo que la app necesita para actualizar la
/// pantalla o abrir su destino. No lleva título ni cuerpo: el contenido se
/// lee del servidor al abrir. Nunca se escribe en un log.
@immutable
class MensajePush {
  const MensajePush({
    required this.tipo,
    required this.recursoTipo,
    required this.recursoId,
    this.avisoId,
    this.estado,
  });

  /// Tipo del aviso (`oferta_recibida`, `mensaje_nuevo`...).
  final String tipo;

  /// `solicitud`, `oferta`, `ticket`...
  final String recursoTipo;
  final int recursoId;

  /// Id del aviso en la bandeja, si el push lo trae (sirve para deduplicar).
  final int? avisoId;

  /// Estado de la solicitud, si el servidor lo manda.
  final String? estado;

  bool get esMensaje => tipo == 'mensaje_nuevo';

  /// Lee la carga `data` de un push; `null` si no trae un destino válido.
  static MensajePush? deDatos(Map<String, dynamic> datos) {
    final recursoTipo = datos['recurso_tipo']?.toString();
    final recursoId = int.tryParse('${datos['recurso_id']}');
    if (recursoTipo == null || recursoTipo.isEmpty || recursoId == null) {
      return null;
    }
    final estado = (datos['estado_solicitud'] ?? datos['estado'])?.toString();
    return MensajePush(
      tipo: datos['tipo']?.toString() ?? '',
      recursoTipo: recursoTipo,
      recursoId: recursoId,
      avisoId: int.tryParse('${datos['aviso_id']}'),
      estado: (estado == null || estado.isEmpty) ? null : estado,
    );
  }
}

/// De dónde llegan los push. La implementación real es Firebase Messaging;
/// sin configuración (o bajo prueba) se usa [FuenteDePushNula].
abstract interface class FuenteDePush {
  /// Ajusta cómo el sistema presenta un push con la app abierta (en iOS, sin
  /// banner propio: lo presenta la app una sola vez).
  Future<void> preparar();

  /// Push recibidos con la app en primer plano.
  Stream<MensajePush> get enPrimerPlano;

  /// Push tocados con la app en segundo plano.
  Stream<MensajePush> get alAbrir;

  /// El push que lanzó la app cerrada, si lo hubo.
  Future<MensajePush?> inicial();
}

/// Sin push: no emite nada ni falla.
class FuenteDePushNula implements FuenteDePush {
  const FuenteDePushNula();

  @override
  Future<void> preparar() async {}

  @override
  Stream<MensajePush> get enPrimerPlano => const Stream.empty();

  @override
  Stream<MensajePush> get alAbrir => const Stream.empty();

  @override
  Future<MensajePush?> inicial() async => null;
}

/// Doble en memoria para pruebas y demo.
class FuenteDePushMemoria implements FuenteDePush {
  FuenteDePushMemoria({this.mensajeInicial});

  MensajePush? mensajeInicial;
  final _primerPlano = StreamController<MensajePush>.broadcast();
  final _abiertos = StreamController<MensajePush>.broadcast();
  int preparaciones = 0;

  void recibir(MensajePush m) => _primerPlano.add(m);
  void tocar(MensajePush m) => _abiertos.add(m);

  @override
  Future<void> preparar() async => preparaciones++;

  @override
  Stream<MensajePush> get enPrimerPlano => _primerPlano.stream;

  @override
  Stream<MensajePush> get alAbrir => _abiertos.stream;

  @override
  Future<MensajePush?> inicial() async => mensajeInicial;
}
