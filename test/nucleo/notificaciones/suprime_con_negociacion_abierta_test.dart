import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/revisor_avisos.dart';
import 'package:flutter_test/flutter_test.dart';

Aviso _aviso(String tipo, {String? estado}) => Aviso(
  id: 1,
  tipo: tipo,
  titulo: 't',
  recursoTipo: 'solicitud',
  recursoId: 3,
  leida: false,
  creadaEn: DateTime(2026, 12, 8),
  estado: estado,
);

void main() {
  group('suprimeConNegociacionAbierta', () {
    test('ofertas y contraofertas se suprimen', () {
      expect(suprimeConNegociacionAbierta(_aviso('oferta_recibida')), isTrue);
      expect(suprimeConNegociacionAbierta(_aviso('precio_cambiado')), isTrue);
    });

    test('lo que cambia el destino no se suprime', () {
      for (final t in [
        'solicitud_adjudicada',
        'solicitud_finalizada',
        'solicitud_rescindida',
        'solicitud_cancelada',
        'oferta_no_adjudicada',
      ]) {
        expect(suprimeConNegociacionAbierta(_aviso(t)), isFalse, reason: t);
      }
    });

    test('con estado manda el destino por estado', () {
      expect(
        suprimeConNegociacionAbierta(
          _aviso('oferta_recibida', estado: 'con_ofertas'),
        ),
        isTrue,
      );
      expect(
        suprimeConNegociacionAbierta(
          _aviso('oferta_recibida', estado: 'adjudicada'),
        ),
        isFalse,
      );
      expect(
        suprimeConNegociacionAbierta(
          _aviso('oferta_recibida', estado: 'cancelada'),
        ),
        isFalse,
      );
    });
  });
}
