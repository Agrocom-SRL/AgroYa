import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// El chat de las dos apps expone las mismas acciones (claves) y usa la
/// misma cabecera compartida. Lo que una app tiene y la otra no (adjuntar
/// foto, mensajes del sistema) queda declarado aquí hasta igualarse.
void main() {
  const cliente = 'lib/cliente/chat/presentation/chat_pantalla.dart';
  const operador = 'lib/operador/negociacion/presentation/chat_pantalla.dart';
  const comunes = [
    'chat-campo',
    'chat-enviar',
    'chat-fallo',
    'chat-solo-lectura',
    'chat-adjuntar',
  ];

  test('las dos apps exponen las mismas acciones del chat', () {
    for (final ruta in [cliente, operador]) {
      final fuente = File(ruta).readAsStringSync();
      for (final clave in comunes) {
        expect(fuente, contains("'$clave'"), reason: '$ruta sin $clave');
      }
    }
  });

  test('las dos apps pintan foto, sistema y error de carga igual', () {
    for (final ruta in [cliente, operador]) {
      final fuente = File(ruta).readAsStringSync();
      for (final pieza in [
        'BurbujaFotoChatCampo(',
        'EventoSistemaChatCampo(',
        'EstadoFalla(',
        'FotoRemota(',
        'elegirFotoParaChat(',
      ]) {
        expect(fuente, contains(pieza), reason: '$ruta sin $pieza');
      }
    }
  });

  test('las dos apps usan la misma cabecera compartida del chat', () {
    for (final ruta in [cliente, operador]) {
      expect(File(ruta).readAsStringSync(), contains('CabeceraChatCampo('));
    }
  });
}
