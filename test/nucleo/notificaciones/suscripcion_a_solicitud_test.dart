import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/presentation/suscripcion_a_solicitud.dart';

void main() {
  late BusDeCambios bus;
  late List<CambioDeSolicitud?> recargas;

  setUp(() {
    bus = BusDeCambios();
    recargas = [];
  });
  tearDown(() => bus.cerrar());

  Widget app({bool conMensajes = false, bool montada = true}) =>
      RepositoryProvider<BusDeCambios>.value(
        value: bus,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: montada
              ? SuscripcionASolicitud(
                  solicitudId: 5,
                  conMensajes: conMensajes,
                  alRecargar: recargas.add,
                  child: const SizedBox(),
                )
              : const SizedBox(),
        ),
      );

  testWidgets('varias fuentes juntas recargan una sola vez', (tester) async {
    await tester.pumpWidget(app());
    bus.publicarCambio(5, fuente: FuenteDeCambio.consulta);
    bus.publicarCambio(
      5,
      fuente: FuenteDeCambio.socket,
      estado: 'adjudicada',
    );
    bus.publicarPrimerPlano();
    await tester.pump(const Duration(milliseconds: 100));
    expect(recargas, isEmpty);
    await tester.pump(const Duration(milliseconds: 400));
    expect(recargas, hasLength(1));
    expect(recargas.single?.estado, 'adjudicada');
  });

  testWidgets('ignora otras solicitudes y, por defecto, los mensajes', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    bus.publicarCambio(6, fuente: FuenteDeCambio.consulta);
    bus.publicarMensaje(5, fuente: FuenteDeCambio.socket);
    await tester.pump(const Duration(seconds: 1));
    expect(recargas, isEmpty);
  });

  testWidgets('con mensajes recarga por un mensaje', (tester) async {
    await tester.pumpWidget(app(conMensajes: true));
    bus.publicarMensaje(5, fuente: FuenteDeCambio.socket);
    await tester.pump(const Duration(seconds: 1));
    expect(recargas, hasLength(1));
    expect(recargas.single?.esMensaje, isTrue);
  });

  testWidgets('el regreso a primer plano recarga sin cambio', (tester) async {
    await tester.pumpWidget(app());
    bus.publicarPrimerPlano();
    await tester.pump(const Duration(seconds: 1));
    expect(recargas, [null]);
  });

  testWidgets('al desmontarse deja de escuchar y cancela lo pendiente', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    bus.publicarCambio(5, fuente: FuenteDeCambio.consulta);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(app(montada: false));
    bus.publicarCambio(5, fuente: FuenteDeCambio.consulta);
    await tester.pump(const Duration(seconds: 1));
    expect(recargas, isEmpty);
  });

  testWidgets('sin bus en el árbol no hace nada', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SuscripcionASolicitud(
          solicitudId: 5,
          alRecargar: recargas.add,
          child: const SizedBox(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(recargas, isEmpty);
  });
}
