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
    // Las claves viven una sola vez, en el redactor compartido; las dos
    // pantallas lo montan.
    final redactor = File(
      'lib/nucleo/marketplace/ui/redactor_chat_campo.dart',
    ).readAsStringSync();
    for (final clave in comunes) {
      expect(redactor, contains("'$clave'"), reason: 'redactor sin $clave');
    }
    for (final ruta in [cliente, operador]) {
      expect(File(ruta).readAsStringSync(), contains('RedactorChatCampo('));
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

  test(
    'las dos apps montan el mismo redactor y el mismo vacío compartidos',
    () {
      for (final ruta in [cliente, operador]) {
        final fuente = File(ruta).readAsStringSync();
        expect(fuente, contains('RedactorChatCampo('), reason: ruta);
        expect(fuente, contains('VacioChatCampo('), reason: ruta);
        expect(fuente, isNot(contains('class _Redactor')), reason: ruta);
        expect(
          fuente,
          isNot(contains('EstadoVacioMarketplace(')),
          reason: ruta,
        );
      }
    },
  );

  test('el redactor y el vacío no tienen copias en las apps', () {
    for (final raiz in ['lib/cliente', 'lib/operador']) {
      for (final f in Directory(raiz).listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final fuente = f.readAsStringSync();
        expect(
          fuente,
          isNot(contains("ValueKey('chat-enviar')")),
          reason: '${f.path} copia el redactor',
        );
        expect(
          fuente,
          isNot(contains("ValueKey('chat-vacio')")),
          reason: '${f.path} copia el vacío',
        );
      }
    }
  });
}
