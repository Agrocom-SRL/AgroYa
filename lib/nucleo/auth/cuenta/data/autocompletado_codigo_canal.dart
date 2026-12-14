import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/autocompletado_codigo.dart';

/// `AutocompletadoCodigo` sobre el canal `com.agrocom.agroya/whatsapp_codigo`.
///
/// Protocolo: Dart invoca `iniciar` y `detener` (sin argumentos); la
/// plataforma invoca hacia Dart `codigoRecibido` con un `String`. Solo se
/// emite si son exactamente 6 dígitos. Si el canal falla se calla: el campo
/// manual es el respaldo. El código no se registra en ningún lado.
class AutocompletadoCodigoCanal implements AutocompletadoCodigo {
  AutocompletadoCodigoCanal({MethodChannel? canal})
    : _canal = canal ?? const MethodChannel(nombreCanal);

  static const nombreCanal = 'com.agrocom.agroya/whatsapp_codigo';

  static final _seisDigitos = RegExp(r'^\d{6}$');

  final MethodChannel _canal;
  StreamController<String>? _controlador;

  StreamController<String> get _flujo =>
      _controlador ??= StreamController<String>.broadcast();

  @override
  Stream<String> get codigos => _flujo.stream;

  @override
  Future<void> iniciar() async {
    _canal.setMethodCallHandler(_alRecibir);
    await _invocar('iniciar');
  }

  @override
  Future<void> detener() async {
    await _invocar('detener');
    _canal.setMethodCallHandler(null);
    final controlador = _controlador;
    _controlador = null;
    await controlador?.close();
  }

  Future<void> _alRecibir(MethodCall llamada) async {
    if (llamada.method != 'codigoRecibido') return;
    final valor = llamada.arguments;
    if (valor is! String || !_seisDigitos.hasMatch(valor)) return;
    final controlador = _controlador;
    if (controlador == null || controlador.isClosed) return;
    controlador.add(valor);
  }

  Future<void> _invocar(String metodo) async {
    try {
      await _canal.invokeMethod<void>(metodo);
    } on MissingPluginException {
      // Sin plugin (iOS, pruebas): el campo manual es el respaldo.
    } on PlatformException {
      // Idem: nunca se relanza al usuario.
    }
  }
}
