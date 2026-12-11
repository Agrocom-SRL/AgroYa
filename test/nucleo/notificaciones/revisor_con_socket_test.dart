import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/nucleo/envivo/domain/canal_en_vivo.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/presentation/revisor_en_primer_plano.dart';

void main() {
  late CanalEnVivoMemoria canal;
  late BusDeCambios bus;
  late PuenteSocket puente;
  var revisiones = 0;

  setUp(() {
    revisiones = 0;
    canal = CanalEnVivoMemoria();
    bus = BusDeCambios();
    puente = PuenteSocket(canal: canal, bus: bus, idDeUsuario: () async => 1);
  });

  tearDown(() => bus.cerrar());

  Future<void> montar(WidgetTester tester) => tester.pumpWidget(
    RepositoryProvider<BusDeCambios>.value(
      value: bus,
      child: RepositoryProvider<PuenteSocket>.value(
        value: puente,
        child: RevisorEnPrimerPlano(
          alRevisar: () async => revisiones++,
          child: const SizedBox(),
        ),
      ),
    ),
  );

  testWidgets('con el socket conectado la consulta pasa de 30 a 120 s y al '
      'caerse vuelve a 30 s', (tester) async {
    await montar(tester);
    expect(revisiones, 1);

    await puente.iniciar();
    await tester.pump();
    expect(puente.conectado.value, isTrue);

    // Espaciada: a los 30 s ya no revisa; a los 120 s sí.
    await tester.pump(const Duration(seconds: 30));
    expect(revisiones, 1);
    await tester.pump(const Duration(seconds: 90));
    expect(revisiones, 2);

    canal.caer();
    await tester.pump();
    expect(puente.conectado.value, isFalse);
    await tester.pump(const Duration(seconds: 30));
    expect(revisiones, 3);
  });

  testWidgets('sin puente sigue cada 30 s', (tester) async {
    await tester.pumpWidget(
      RevisorEnPrimerPlano(
        alRevisar: () async => revisiones++,
        child: const SizedBox(),
      ),
    );
    await tester.pump(const Duration(seconds: 30));
    expect(revisiones, 2);
  });

  testWidgets('al volver a primer plano reconecta si estaba caído', (
    tester,
  ) async {
    await montar(tester);
    await puente.iniciar();
    await tester.pump();
    canal.caer();
    await tester.pump();
    expect(canal.conexiones, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(canal.conexiones, 2);
    expect(puente.conectado.value, isTrue);
  });

  testWidgets('un cambio del socket revisa enseguida, repasa a los 3 s y '
      'la campana relee tras cada revisión', (tester) async {
    await montar(tester);
    expect(revisiones, 1);
    var campana = 0;
    final sub = bus.bandejaCambio.listen((_) => campana++);

    bus.publicarCambio(
      5,
      fuente: FuenteDeCambio.socket,
      tipoDeAviso: 'oferta_recibida',
    );
    bus.publicarCambio(5, fuente: FuenteDeCambio.socket);
    await tester.pump(const Duration(milliseconds: 300));
    // Dos cambios seguidos, una sola revisión.
    expect(revisiones, 2);
    expect(campana, 1);

    await tester.pump(const Duration(seconds: 3));
    expect(revisiones, 3);
    expect(campana, 2);
    unawaited(sub.cancel());
  });

  testWidgets('los cambios de la propia consulta no vuelven a revisar', (
    tester,
  ) async {
    await montar(tester);
    bus.publicarCambio(5, fuente: FuenteDeCambio.consulta);
    await tester.pump(const Duration(seconds: 5));
    expect(revisiones, 1);
  });
}
