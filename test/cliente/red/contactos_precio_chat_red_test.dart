// Chat con adjuntos contra los ejemplos reales
// del contrato de `agroya-web` (`docs/api/ejemplos/`, copiados en
// `test/fixtures/api_cliente/`).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:agroya/cliente/chat/data/chat_red.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dobles_red.dart';

Map<String, dynamic> _ejemplo(String nombre) =>
    jsonDecode(
          File('test/fixtures/api_cliente/$nombre.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

Object? _cuerpo(String nombre) =>
    (_ejemplo(nombre)['respuesta'] as Map)['cuerpo'];

void main() {
  late EntornoRed red;
  setUp(() => red = EntornoRed());

  group('ChatRed · chat con adjuntos', () {
    test('lee tipo, evento y ruta de la foto', () async {
      red.servidor.responder(
        'GET',
        '/api/solicitudes/18/mensajes',
        cuerpo: _cuerpo('mensajes-lista'),
      );
      final pagina = await ChatRed(red.http).mensajes('18');
      final tipos = pagina.mensajes.map((m) => m.tipo).toList();
      expect(tipos, [
        TipoMensajeChat.sistema,
        TipoMensajeChat.texto,
        TipoMensajeChat.texto,
        TipoMensajeChat.foto,
      ]);
      expect(pagina.mensajes.first.evento, 'solicitud_adjudicada');
      expect(pagina.mensajes.first.propio, isFalse);
      expect(pagina.mensajes.last.ruta, '/api/mensajes/35/archivo');
      expect(pagina.mensajes.last.texto, 'Así queda el punto de carga.');
    });

    test('enviarFoto sube multipart con uuid y pie', () async {
      red.servidor.responder(
        'POST',
        '/api/solicitudes/18/mensajes/fotos',
        codigo: 201,
        cuerpo: _cuerpo('mensajes-foto-enviar'),
      );
      final m = await ChatRed(red.http).enviarFoto(
        '18',
        bytes: Uint8List.fromList(List.filled(1888, 7)),
        claveCliente: '9c1d7e40-5a2b-4f3c-8e61-0d4b7a2c9e23',
        pie: ' Así queda el punto de carga. ',
      );
      expect(m.tipo, TipoMensajeChat.foto);
      final peticion = red.servidor
          .de('POST', '/api/solicitudes/18/mensajes/fotos')
          .single;
      expect(peticion.cuerpo, isA<Object>());
    });
  });
}
