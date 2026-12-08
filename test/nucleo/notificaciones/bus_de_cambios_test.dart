import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';

void main() {
  test('reparte los cambios por solicitud', () async {
    final bus = BusDeCambios();
    addTearDown(bus.cerrar);
    final de7 = <CambioDeSolicitud>[];
    final todos = <CambioDeSolicitud>[];
    bus.cambiosDe(7).listen(de7.add);
    bus.cambios.listen(todos.add);

    bus.publicarCambio(
      7,
      fuente: FuenteDeCambio.consulta,
      estado: 'adjudicada',
      tipoDeAviso: 'solicitud_adjudicada',
    );
    bus.publicarCambio(8, fuente: FuenteDeCambio.push);
    bus.publicarMensaje(7, fuente: FuenteDeCambio.socket);
    await Future<void>.delayed(Duration.zero);

    expect(todos, hasLength(3));
    expect(de7, hasLength(2));
    expect(de7.first.estado, 'adjudicada');
    expect(de7.first.tipoDeAviso, 'solicitud_adjudicada');
    expect(de7.first.esMensaje, isFalse);
    expect(de7.last.esMensaje, isTrue);
    expect(de7.last.estado, isNull);
  });

  test('avisa el regreso a primer plano y los cambios de la bandeja', () async {
    final bus = BusDeCambios();
    addTearDown(bus.cerrar);
    var primerPlano = 0;
    var bandeja = 0;
    bus.alVolverAPrimerPlano.listen((_) => primerPlano++);
    bus.bandejaCambio.listen((_) => bandeja++);

    bus.publicarPrimerPlano();
    bus.avisarBandeja();
    await Future<void>.delayed(Duration.zero);

    expect(primerPlano, 1);
    expect(bandeja, 1);
  });

  test('publicar tras cerrar no lanza', () {
    final bus = BusDeCambios()..cerrar();
    expect(
      () => bus.publicarCambio(1, fuente: FuenteDeCambio.consulta),
      returnsNormally,
    );
    expect(bus.publicarPrimerPlano, returnsNormally);
  });
}
