import 'dart:async';

import 'package:flutter/foundation.dart';

import 'categoria_aviso.dart';

/// Un push del servidor, reducido a lo que la app necesita para actualizar la
/// pantalla o abrir su destino. No lleva título ni cuerpo (salvo en el modo
/// «solo datos» de la alarma): el contenido se lee del servidor al abrir. Nunca se escribe en un log.
@immutable
class MensajePush {
  const MensajePush({
    required this.tipo,
    required this.recursoTipo,
    required this.recursoId,
    this.avisoId,
    this.estado,
    this.categoria = CategoriaAviso.cuenta,
    this.alarma = false,
    this.titulo,
    this.cuerpo,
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

  /// Categoría del aviso (canal y sonido). Un push anterior al catálogo de
  /// categorías trae solo `data.canal`: se deduce de él y del tipo.
  final CategoriaAviso categoria;

  /// `data.alarma == "1"`: nueva solicitud con carácter de alarma.
  final bool alarma;

  /// Texto del aviso cuando llega dentro de `data` (modo «solo datos» de la
  /// alarma, `FCM_ALARMA_SOLO_DATOS`); en el modo normal lo muestra el sistema.
  final String? titulo;
  final String? cuerpo;

  bool get esMensaje => tipo == 'mensaje_nuevo';

  /// Lee la carga `data` de un push; `null` si no trae un destino válido.
  static MensajePush? deDatos(Map<String, dynamic> datos) {
    // `data.carga` (`recurso_tipo:recurso_id`) respalda a los dos campos.
    final carga = datos['carga']?.toString() ?? '';
    final corte = carga.lastIndexOf(':');
    final recursoTipo =
        datos['recurso_tipo']?.toString() ??
        (corte > 0 ? carga.substring(0, corte) : null);
    final recursoId =
        int.tryParse('${datos['recurso_id']}') ??
        (corte > 0 ? int.tryParse(carga.substring(corte + 1)) : null);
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
      categoria: CategoriaAviso.deDatos(datos),
      alarma: '${datos['alarma']}' == '1',
      titulo: datos['titulo']?.toString(),
      cuerpo: datos['cuerpo']?.toString(),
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
