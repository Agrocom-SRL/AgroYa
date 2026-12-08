import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/nucleo/notificaciones/domain/destino_por_estado.dart';

void main() {
  const casos = {
    'abierta': DestinoDeSolicitud.negociacion,
    'con_ofertas': DestinoDeSolicitud.negociacion,
    'en_acuerdo': DestinoDeSolicitud.negociacion,
    'adjudicada': DestinoDeSolicitud.trabajo,
    'en_ejecucion': DestinoDeSolicitud.trabajo,
    'finalizada': DestinoDeSolicitud.trabajoParaCalificar,
    'calificada': DestinoDeSolicitud.trabajoParaCalificar,
    'cancelada': DestinoDeSolicitud.detalle,
    'rescindida': DestinoDeSolicitud.detalle,
    'disputada': DestinoDeSolicitud.detalle,
    'borrador': DestinoDeSolicitud.detalle,
    'algo_nuevo': DestinoDeSolicitud.detalle,
  };
  casos.forEach((estado, destino) {
    test('$estado lleva a ${destino.name}', () {
      expect(destinoPorEstado(estado), destino);
    });
  });

  test('sin estado lleva al detalle', () {
    expect(destinoPorEstado(null), DestinoDeSolicitud.detalle);
  });
}
