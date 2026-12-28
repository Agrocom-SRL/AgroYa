// Las fotos del avance contra la API (ADR 0104 de `agroya-web`): rutas,
// campos, mapeo y rechazos.

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/trabajo/data/avances_red.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../cliente/red/dobles_red.dart';
import '../../marketplace/dobles_foto.dart';

const _ruta = '/api/solicitudes/31/avances';

Map<String, dynamic> _avance({int id = 7, String? miniatura}) => {
  'id': id,
  'uuid_cliente': '0b7c1f6e-6f0f-4f0b-9a55-2f8f4a3c9d10',
  'solicitud_id': 31,
  'comentario': 'Lote norte listo',
  'url': '/api/avances/$id/archivo?firma=x',
  'url_miniatura': miniatura,
  'url_media': null,
  'bytes': 120400,
  'propio': true,
  'puede_quitar': true,
  'creado_en': '2026-12-28T14:05:00Z',
};

void main() {
  late EntornoRed red;
  late AvancesRed avances;

  setUp(() {
    red = EntornoRed();
    avances = AvancesRed(MarketplaceHttp(red.api));
  });

  test('lista las fotos y lo que el servidor deja hacer', () async {
    red.servidor.responder(
      'GET',
      _ruta,
      cuerpo: {
        'avances': [
          _avance(id: 8, miniatura: '/mini/8'),
          _avance(),
          {'id': 9},
        ],
        'puede_subir': true,
        'maximo': 12,
      },
    );
    final r = await avances.listar(31);
    expect(r.fotos.map((f) => f.id), [8, 7], reason: 'omite la ilegible');
    expect(r.fotos.first.miniatura, '/mini/8');
    expect(r.fotos.last.miniatura, '/api/avances/7/archivo?firma=x');
    expect(r.fotos.last.puedeQuitar, isTrue);
    expect(r.fotos.last.creadoEn, DateTime.utc(2026, 12, 28, 14, 5).toLocal());
    expect(r.puedeSubir, isTrue);
    expect(r.maximo, 12);
  });

  test('sube la foto con su identificador y el comentario', () async {
    red.servidor.responder(
      'POST',
      _ruta,
      codigo: 201,
      cuerpo: {'avance': _avance()},
    );
    final r = await avances.subir(
      31,
      uuid: 'u-1',
      bytes: fotoDePrueba,
      comentario: ' Lote norte listo ',
      alAvanzar: (_) {},
    );
    expect(r.id, 7);
    final cuerpo = red.servidor.de('POST', _ruta).single.cuerpo! as FormData;
    expect(cuerpo.files.single.key, 'archivo');
    expect(
      {for (final f in cuerpo.fields) f.key: f.value},
      {'uuid_cliente': 'u-1', 'comentario': 'Lote norte listo'},
    );
  });

  test('sin comentario no manda el campo', () async {
    red.servidor.responder('POST', _ruta, cuerpo: {'avance': _avance()});
    await avances.subir(31, uuid: 'u-1', bytes: fotoDePrueba, comentario: ' ');
    final cuerpo = red.servidor.de('POST', _ruta).single.cuerpo! as FormData;
    expect(cuerpo.fields.map((f) => f.key), ['uuid_cliente']);
  });

  for (final (codigo, motivo) in [
    (409, 'estado_no_permite_avances'),
    (403, 'aceptacion_pendiente'),
  ]) {
    test('un $codigo llega con el mensaje del servidor', () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: codigo,
        cuerpo: {'message': 'Mensaje del servidor.', 'motivo': motivo},
      );
      await expectLater(
        avances.subir(31, uuid: 'u-1', bytes: fotoDePrueba),
        throwsA(
          isA<OperacionRechazada>()
              .having((e) => e.codigo, 'codigo', codigo)
              .having((e) => e.mensaje, 'mensaje', 'Mensaje del servidor.'),
        ),
      );
    });
  }

  test('sin red lanza SinConexion', () async {
    red.servidor.sinRed = true;
    await expectLater(
      avances.subir(31, uuid: 'u-1', bytes: fotoDePrueba),
      throwsA(isA<SinConexion>()),
    );
  });

  test('quita la foto', () async {
    red.servidor.responder('DELETE', '$_ruta/7', codigo: 204);
    await avances.quitar(31, 7);
    expect(red.servidor.de('DELETE', '$_ruta/7'), hasLength(1));
  });
}
