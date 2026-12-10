import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import '../domain/ajustes_de_avisos.dart';

/// `AjustesDeAvisos` sobre un canal de plataforma propio de Android
/// (`MainActivity`). Si el canal no responde (pruebas, iOS) no hace nada y
/// dice que todo está en orden: nunca bloquea nada por no poder preguntar.
class AjustesDeAvisosNativos implements AjustesDeAvisos {
  const AjustesDeAvisosNativos();

  static const _canal = MethodChannel('com.agrocom.agroya/avisos');

  @override
  bool get esAndroid {
    try {
      return Platform.isAndroid;
    } on Object {
      return false;
    }
  }

  Future<T?> _llamar<T>(String metodo, [Object? argumentos]) async {
    if (!esAndroid) return null;
    try {
      return await _canal.invokeMethod<T>(metodo, argumentos);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> abrirCanal(String canalAndroid) =>
      _llamar<void>('abrirCanal', canalAndroid);

  @override
  Future<bool> canalSilenciado(String canalAndroid) async =>
      await _llamar<bool>('canalSilenciado', canalAndroid) ?? false;

  @override
  Future<bool> pantallaCompletaPermitida() async =>
      await _llamar<bool>('pantallaCompletaPermitida') ?? true;

  @override
  Future<void> abrirPantallaCompleta() =>
      _llamar<void>('abrirPantallaCompleta');
}
