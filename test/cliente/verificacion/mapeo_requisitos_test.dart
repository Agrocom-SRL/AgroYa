// Mapeo de los requisitos del cliente (ADR 0098 de la API). La página del
// estado de la cuenta es la común de `nucleo` (ADR 0060, fase 2) y se prueba
// en `test/nucleo/cuenta/puerta_aprobacion_test.dart`.

import 'package:agroya/cliente/verificacion/data/mapeo_verificacion.dart';
import 'package:agroya/cliente/verificacion/domain/verificacion.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _requisitoSinSubir(String tipo) => {
  'tipo': tipo,
  'pagina': null,
  'obligatorio': true,
  'estado': 'sin_subir',
  'vigente': null,
  'reemplazo_pendiente': null,
  'reemplazo_rechazado': null,
  'version_actual': null,
  'puede_subir': true,
};

void main() {
  group('mapeo de requisitos', () {
    test('cliente nuevo: selfie y cédula por los dos lados sin subir', () {
      final v = verificacionDesdeJson({
        'verificacion': {
          'estado': 'pendiente',
          'siguiente_paso': 'subir_documentos',
          'documentos_faltantes': [
            'selfie',
            'cedula_anverso',
            'cedula_reverso',
          ],
          'requisitos': [
            _requisitoSinSubir('selfie'),
            _requisitoSinSubir('cedula_anverso'),
            _requisitoSinSubir('cedula_reverso'),
          ],
          'documentos': <Object?>[],
        },
      });
      expect(v.documentosFaltantes, TipoFotoVerificacion.pedidas);
      expect(v.tiposAMostrar, TipoFotoVerificacion.pedidas);
      for (final t in TipoFotoVerificacion.pedidas) {
        expect(v.requisito(t)!.puedeSubir, isTrue);
        expect(v.requisito(t)!.versionActual, isNull);
      }
    });

    test('cliente aprobado con su documento anterior: sin cédulas', () {
      final v = verificacionDesdeJson({
        'verificacion': {
          'estado': 'aprobado',
          'siguiente_paso': 'listo',
          'documentos_faltantes': <String>[],
          'requisitos': [
            {..._requisitoSinSubir('selfie'), 'estado': 'aprobado'},
            {
              ..._requisitoSinSubir('documento_identidad'),
              'obligatorio': false,
              'estado': 'aprobado',
              'puede_subir': false,
            },
          ],
        },
      });
      expect(v.tiposAMostrar, [
        TipoFotoVerificacion.selfie,
        TipoFotoVerificacion.documentoIdentidad,
      ]);
      expect(v.requisito(TipoFotoVerificacion.cedulaAnverso), isNull);
    });

    test('sin requisitos se piden las tres fotos', () {
      final v = verificacionDesdeJson({
        'verificacion': {'estado': 'pendiente'},
      });
      expect(v.tiposAMostrar, TipoFotoVerificacion.pedidas);
    });
  });
}
