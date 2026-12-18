// Verificación de identidad del cliente contra la API
// (`/api/verificacion`): el mapeo de los cuerpos del contrato y los tres
// endpoints, con el servidor falso (selfie con `capturada_en`, documento,
// 401, 403, 404, 422 y corte de red).

import 'dart:typed_data';

import 'package:agroya/cliente/verificacion/data/mapeo_verificacion.dart';
import 'package:agroya/cliente/verificacion/data/verificacion_red.dart';
import 'package:agroya/cliente/verificacion/domain/verificacion.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';

Map<String, Object?> _cuerpo({
  String estado = 'pendiente',
  String? motivo,
  String paso = 'subir_documentos',
  List<String> faltantes = const ['selfie', 'cedula_anverso', 'cedula_reverso'],
  bool oficina = false,
  List<Map<String, Object?>> documentos = const [],
}) => {
  'verificacion': {
    'estado': estado,
    'motivo_rechazo': motivo,
    'siguiente_paso': paso,
    'documentos_faltantes': faltantes,
    'verificada_por_oficina': oficina,
    'documentos': documentos,
  },
};

CapturaVerificacion _captura(
  TipoFotoVerificacion tipo, {
  DateTime? capturadaEn,
}) => CapturaVerificacion(
  tipo: tipo,
  bytes: Uint8List.fromList([1, 2, 3]),
  capturadaEn: capturadaEn ?? DateTime.utc(2026, 12, 8, 14, 15),
);

void main() {
  group('mapeo de GET /api/verificacion', () {
    test('`inicio` (terminal, ADR 0066) no cae a «en revisión»', () {
      final v = verificacionDesdeJson(
        _cuerpo(estado: 'pendiente', paso: 'inicio', faltantes: const []),
      );
      expect(v.siguientePaso, SiguientePasoVerificacion.inicio);
    });

    test('cuenta pendiente que debe subir las dos fotos', () {
      final v = verificacionDesdeJson(_cuerpo());
      expect(v.estado, EstadoVerificacion.pendiente);
      expect(v.siguientePaso, SiguientePasoVerificacion.subirDocumentos);
      expect(v.documentosFaltantes, [
        TipoFotoVerificacion.selfie,
        TipoFotoVerificacion.cedulaAnverso,
        TipoFotoVerificacion.cedulaReverso,
      ]);
      expect(v.verificadaPorOficina, isFalse);
      expect(v.fotos, isEmpty);
      expect(v.motivoRechazo, isNull);
      expect(v.admiteFotos, isTrue);
    });

    test('cuenta rechazada: motivo, foto rechazada con su motivo', () {
      final v = verificacionDesdeJson(
        _cuerpo(
          estado: 'rechazado',
          motivo: 'La selfie no es tuya',
          paso: 'corregir',
          faltantes: ['selfie'],
          documentos: [
            {
              'id': 41,
              'tipo': 'selfie',
              'estado': 'rechazado',
              'motivo_rechazo': 'Sale con lentes oscuros',
              'subido_en': '2026-12-08T10:15:00-04:00',
            },
            {
              'id': 40,
              'tipo': 'documento_identidad',
              'estado': 'aprobado',
              'motivo_rechazo': null,
              'subido_en': '2026-12-07T09:00:00-04:00',
            },
          ],
        ),
      );
      expect(v.estado, EstadoVerificacion.rechazado);
      expect(v.motivoRechazo, 'La selfie no es tuya');
      expect(v.siguientePaso, SiguientePasoVerificacion.corregir);
      expect(v.documentosFaltantes, [TipoFotoVerificacion.selfie]);
      final selfie = v.ultima(TipoFotoVerificacion.selfie)!;
      expect(selfie.id, 41);
      expect(selfie.estado, EstadoFotoVerificacion.rechazado);
      expect(selfie.motivoRechazo, 'Sale con lentes oscuros');
      expect(selfie.subidoEn, isNotNull);
      final doc = v.ultima(TipoFotoVerificacion.documentoIdentidad)!;
      expect(doc.estado, EstadoFotoVerificacion.aprobado);
      expect(doc.motivoRechazo, isNull);
    });

    test('verificada por la oficina, sin fotos: sigue pidiendo completar', () {
      final v = verificacionDesdeJson(
        _cuerpo(estado: 'aprobado', paso: 'listo', oficina: true),
      );
      expect(v.estado, EstadoVerificacion.aprobado);
      expect(v.siguientePaso, SiguientePasoVerificacion.listo);
      expect(v.verificadaPorOficina, isTrue);
      expect(v.documentosFaltantes, hasLength(3));
    });

    test('en revisión, suspendido y baja', () {
      expect(
        verificacionDesdeJson(
          _cuerpo(paso: 'en_revision', faltantes: const []),
        ).siguientePaso,
        SiguientePasoVerificacion.enRevision,
      );
      final suspendida = verificacionDesdeJson(
        _cuerpo(estado: 'suspendido', paso: 'suspendido'),
      );
      expect(suspendida.estado, EstadoVerificacion.suspendido);
      expect(suspendida.admiteFotos, isFalse);
      final baja = verificacionDesdeJson(_cuerpo(estado: 'baja', paso: 'baja'));
      expect(baja.estado, EstadoVerificacion.baja);
      expect(baja.admiteFotos, isFalse);
    });

    test('un valor desconocido no se lee como aprobado ni como listo', () {
      final v = verificacionDesdeJson(
        _cuerpo(estado: 'raro', paso: 'otro_paso'),
      );
      expect(v.estado, EstadoVerificacion.pendiente);
      expect(v.siguientePaso, SiguientePasoVerificacion.enRevision);
    });

    test('un cuerpo sin «verificacion» es una operación rechazada', () {
      expect(
        () => verificacionDesdeJson(const {}),
        throwsA(isA<OperacionRechazada>()),
      );
    });
  });

  group('VerificacionRed', () {
    late EntornoRed red;
    late VerificacionRed repo;

    setUp(() {
      red = EntornoRed();
      repo = VerificacionRed(MarketplaceHttp(red.api));
    });

    test('ver: GET /api/verificacion con el token', () async {
      red.servidor.responder('GET', '/api/verificacion', cuerpo: _cuerpo());
      final v = await repo.ver();
      expect(v.siguientePaso, SiguientePasoVerificacion.subirDocumentos);
      final p = red.servidor.de('GET', '/api/verificacion').single;
      expect(p.token, 'Bearer tok');
    });

    test(
      'selfie: POST con _method=PUT y multipart con «archivo» y «capturada_en» en ISO 8601 '
      'con zona',
      () async {
        red.servidor.responder(
          'POST',
          '/api/verificacion/selfie',
          cuerpo: _cuerpo(
            paso: 'subir_documentos',
            faltantes: ['documento_identidad'],
          ),
        );
        final v = await repo.subirSelfie(_captura(TipoFotoVerificacion.selfie));
        expect(v.documentosFaltantes, [
          TipoFotoVerificacion.documentoIdentidad,
        ]);
        final form =
            red.servidor.de('POST', '/api/verificacion/selfie').single.cuerpo
                as FormData;
        expect(form.fields.map((e) => e.key), ['capturada_en', '_method']);
        expect(form.fields.last.value, 'PUT');
        final capturada = form.fields.first.value;
        expect(capturada, '2026-12-08T14:15:00.000Z');
        expect(DateTime.parse(capturada).isUtc, isTrue);
        expect(form.files.single.key, 'archivo');
        expect(form.files.single.value.length, 3);
      },
    );

    test(
      'documento: POST con _method=PUT y multipart con «tipo» y «archivo»',
      () async {
        red.servidor.responder(
          'POST',
          '/api/verificacion/documento',
          cuerpo: _cuerpo(paso: 'en_revision', faltantes: const []),
        );
        final v = await repo.subirDocumento(
          _captura(TipoFotoVerificacion.cedulaReverso),
        );
        expect(v.siguientePaso, SiguientePasoVerificacion.enRevision);
        final form =
            red.servidor.de('POST', '/api/verificacion/documento').single.cuerpo
                as FormData;
        expect(form.fields.map((e) => '${e.key}=${e.value}'), [
          'tipo=cedula_reverso',
          '_method=PUT',
        ]);
        expect(form.files.single.key, 'archivo');
      },
    );

    test('422 por selfie vieja: el motivo de «capturada_en» llega', () async {
      red.servidor.responder(
        'POST',
        '/api/verificacion/selfie',
        codigo: 422,
        cuerpo: {
          'message': 'La selfie no es reciente.',
          'errors': {
            'capturada_en': ['Toma la selfie ahora mismo.'],
          },
        },
      );
      await expectLater(
        repo.subirSelfie(_captura(TipoFotoVerificacion.selfie)),
        throwsA(
          isA<OperacionRechazada>()
              .having((e) => e.codigo, 'codigo', 422)
              .having(
                (e) => e.errores['capturada_en'],
                'capturada_en',
                'Toma la selfie ahora mismo.',
              ),
        ),
      );
    });

    test('403, 404 y 401 se traducen a operación rechazada', () async {
      for (final codigo in [401, 403, 404]) {
        red.servidor.responder('GET', '/api/verificacion', codigo: codigo);
        await expectLater(
          repo.ver(),
          throwsA(
            isA<OperacionRechazada>().having((e) => e.codigo, 'codigo', codigo),
          ),
        );
      }
    });

    test('sin red: SinConexion, en la lectura y en el envío', () async {
      red.servidor.sinRed = true;
      await expectLater(repo.ver(), throwsA(isA<SinConexion>()));
      await expectLater(
        repo.subirDocumento(_captura(TipoFotoVerificacion.documentoIdentidad)),
        throwsA(isA<SinConexion>()),
      );
    });
  });
}
