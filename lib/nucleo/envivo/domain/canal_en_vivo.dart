import 'dart:async';

import 'package:flutter/foundation.dart';

enum EstadoCanal { apagado, conectando, conectado, caido }

/// Un evento recibido por un canal. [datos] es el JSON ya decodificado; no se
/// escribe en logs.
@immutable
class EventoEnVivo {
  const EventoEnVivo({
    required this.canal,
    required this.evento,
    required this.datos,
  });

  final String canal;
  final String evento;
  final Map<String, dynamic> datos;
}

/// Canal en vivo con el servidor: el socket **avisa** y la API decide. Es una
/// mejora, no un requisito: apagado o caído, la app sigue con su consulta.
abstract class CanalEnVivo {
  /// `false` si no hay configuración: nada se conecta y nada falla.
  bool get habilitado;

  EstadoCanal get estado;
  Stream<EstadoCanal> get estados;
  Stream<EventoEnVivo> get eventos;

  /// Abre la conexión (repetirlo no duplica nada). Reintenta solo, con espera
  /// creciente, hasta [cerrar].
  Future<void> conectar();

  /// Pide suscribirse a un canal privado; se repite sola al reconectar.
  Future<void> suscribir(String canal);
  Future<void> desuscribir(String canal);

  /// Cierra y no reconecta.
  Future<void> cerrar();
}

/// Doble en memoria para pruebas y demo: no usa red.
class CanalEnVivoMemoria implements CanalEnVivo {
  CanalEnVivoMemoria({this.habilitado = true});

  @override
  final bool habilitado;

  final _estados = StreamController<EstadoCanal>.broadcast();
  final _eventos = StreamController<EventoEnVivo>.broadcast();
  final canalesSuscritos = <String>{};
  var _estado = EstadoCanal.apagado;
  var conexiones = 0;
  var cerrado = false;

  @override
  EstadoCanal get estado => _estado;
  @override
  Stream<EstadoCanal> get estados => _estados.stream;
  @override
  Stream<EventoEnVivo> get eventos => _eventos.stream;

  void _poner(EstadoCanal e) {
    _estado = e;
    _estados.add(e);
  }

  @override
  Future<void> conectar() async {
    if (!habilitado) return;
    cerrado = false;
    if (_estado == EstadoCanal.conectado) return;
    conexiones++;
    _poner(EstadoCanal.conectado);
  }

  /// Simula la caída del socket.
  void caer() => _poner(EstadoCanal.caido);

  /// Simula un evento del servidor.
  void emitir(EventoEnVivo e) => _eventos.add(e);

  @override
  Future<void> suscribir(String canal) async => canalesSuscritos.add(canal);
  @override
  Future<void> desuscribir(String canal) async =>
      canalesSuscritos.remove(canal);

  @override
  Future<void> cerrar() async {
    cerrado = true;
    canalesSuscritos.clear();
    _poner(EstadoCanal.apagado);
  }
}
