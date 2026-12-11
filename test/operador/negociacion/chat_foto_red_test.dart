// `MensajesRed` del operador: subida de fotos del chat (multipart) y
// descarga autenticada del archivo, contra un servidor falso.

import 'dart:convert';
import 'dart:typed_data';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/negociacion/data/negociacion_red.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

const _ruta = '/api/solicitudes/10/mensajes/fotos';

Map<String, dynamic> _mensajeFoto() => {
  'mensaje': {
    'id': 35,
    'uuid_cliente': 'u-1',
    'solicitud_id': 10,
    'propio': true,
    'tipo': 'foto',
    'texto': 'Así queda',
    'url': '/api/mensajes/35/archivo',
    'creado_en': '2026-12-08T12:00:00+00:00',
  },
};

Map<String, String> _campos(Peticion p) => {
  for (final f in (p.cuerpo! as FormData).fields) f.key: f.value,
};

void main() {
  late EntornoRed e;
  late MensajesRed repo;
  final bytes = Uint8List.fromList(List.filled(64, 7));

  setUp(() {
    e = EntornoRed();
    repo = MensajesRed(MarketplaceHttp(e.api));
  });

  test('enviarFoto sube multipart con uuid_cliente, pie y archivo', () async {
    e.servidor.responder('POST', _ruta, codigo: 201, cuerpo: _mensajeFoto());
    final m = await repo.enviarFoto(
      10,
      uuidCliente: 'u-1',
      bytes: bytes,
      pie: '  Así queda  ',
    );
    expect(m.tipo, TipoMensajeChat.foto);
    expect(m.ruta, '/api/mensajes/35/archivo');
    final p = e.servidor.de('POST', _ruta).single;
    expect(p.cuerpo, isA<FormData>());
    expect(_campos(p), {'uuid_cliente': 'u-1', 'texto': 'Así queda'});
    final archivos = (p.cuerpo! as FormData).files;
    expect(archivos.single.key, 'archivo');
    expect(archivos.single.value.length, bytes.length);
  });

  test('sin pie no manda «texto»', () async {
    e.servidor.responder('POST', _ruta, codigo: 201, cuerpo: _mensajeFoto());
    await repo.enviarFoto(10, uuidCliente: 'u-1', bytes: bytes, pie: '  ');
    expect(_campos(e.servidor.de('POST', _ruta).single), {
      'uuid_cliente': 'u-1',
    });
  });

  test('el reintento reenvía el mismo uuid_cliente', () async {
    e.servidor.responder(
      'POST',
      _ruta,
      secuencia: [
        (500, {'message': 'x'}),
        (201, _mensajeFoto()),
      ],
    );
    await expectLater(
      repo.enviarFoto(10, uuidCliente: 'u-1', bytes: bytes),
      throwsA(isA<OperacionRechazada>()),
    );
    final m = await repo.enviarFoto(10, uuidCliente: 'u-1', bytes: bytes);
    expect(m.uuidCliente, 'u-1');
    final claves = e.servidor
        .de('POST', _ruta)
        .map((p) => _campos(p)['uuid_cliente'])
        .toList();
    expect(claves, ['u-1', 'u-1']);
  });

  test('422 evidencia_muy_grande trae el mensaje del servidor', () async {
    e.servidor.responder(
      'POST',
      _ruta,
      codigo: 422,
      cuerpo: {
        'message': 'La foto pesa demasiado.',
        'codigo': 'evidencia_muy_grande',
      },
    );
    await expectLater(
      repo.enviarFoto(10, uuidCliente: 'u-1', bytes: bytes),
      throwsA(
        isA<OperacionRechazada>()
            .having((x) => x.mensaje, 'mensaje', 'La foto pesa demasiado.')
            .having((x) => x.codigo, 'codigo', 422),
      ),
    );
  });

  test('409 chat_cerrado llega como motivo', () async {
    e.servidor.responder(
      'POST',
      _ruta,
      codigo: 409,
      cuerpo: {'message': 'El chat está cerrado.', 'codigo': 'chat_cerrado'},
    );
    await expectLater(
      repo.enviarFoto(10, uuidCliente: 'u-1', bytes: bytes),
      throwsA(
        isA<OperacionRechazada>().having(
          (x) => x.motivo,
          'motivo',
          'chat_cerrado',
        ),
      ),
    );
  });

  test('sin red, enviarFoto lanza SinConexion', () async {
    e.servidor.sinRed = true;
    await expectLater(
      repo.enviarFoto(10, uuidCliente: 'u-1', bytes: bytes),
      throwsA(isA<SinConexion>()),
    );
  });

  test('archivo descarga la ruta con el token de la sesión', () async {
    e.servidor.responder('GET', '/api/mensajes/35/archivo', cuerpo: 'FOTO');
    final datos = await repo.archivo('/api/mensajes/35/archivo');
    expect(utf8.decode(datos), contains('FOTO'));
    final p = e.servidor.de('GET', '/api/mensajes/35/archivo').single;
    expect(p.token, 'Bearer tok');
  });
}
