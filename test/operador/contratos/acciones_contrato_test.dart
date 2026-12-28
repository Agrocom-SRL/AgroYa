// El cubit del contrato solo recuerda que la hoja de «Rescindir trabajo» o la
// pantalla de calificar ya terminaron con el servidor. Las llamadas viven en
// `test/nucleo/trabajo/` y `test/operador/calificar_cliente/`.

import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/acciones_contrato_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AccionesContratoCubit', () {
    late AccionesContratoCubit cubit;

    setUp(() => cubit = AccionesContratoCubit(10));
    tearDown(() => cubit.close());

    test('empieza sin rescindir ni calificar', () {
      expect(cubit.solicitudId, 10);
      expect(cubit.state.rescindido, isFalse);
      expect(cubit.state.calificado, isFalse);
    });

    test('terminar lo registra en el servidor una sola vez', () async {
      final repo = ContratosDemo();
      await cubit.terminar(repo);
      expect(cubit.state.terminado, isTrue);
      expect(cubit.state.fallo, isNull);
      expect(
        (await repo.trabajoPorSolicitud(10))!.estado,
        EstadoContrato.finalizado,
      );
    });

    test('terminar sin red avisa y se puede reintentar', () async {
      final repo = ContratosDemo()..sinRed = true;
      await cubit.terminar(repo);
      expect(cubit.state.terminado, isFalse);
      expect(cubit.state.terminando, isFalse);
      expect(cubit.state.fallo, FalloTerminar.sinConexion);
      repo.sinRed = false;
      await cubit.terminar(repo);
      expect(cubit.state.terminado, isTrue);
      expect(cubit.state.fallo, isNull);
    });

    test('un trabajo que ya no está en marcha es un 409', () async {
      final repo = ContratosDemo()..marcarRescindido(10);
      await cubit.terminar(repo);
      expect(cubit.state.fallo, FalloTerminar.noPermitido);
    });

    test('la rescisión confirmada deja el contrato rescindido', () {
      cubit.rescisionConfirmada();
      expect(cubit.state.rescindido, isTrue);
      expect(cubit.state.calificado, isFalse);
    });

    test('la calificación registrada deja el contrato calificado', () {
      cubit.calificacionRegistrada();
      expect(cubit.state.calificado, isTrue);
      expect(cubit.state.rescindido, isFalse);
    });

    test('rescindir y después calificar conserva las dos cosas', () {
      cubit
        ..rescisionConfirmada()
        ..calificacionRegistrada();
      expect(cubit.state.rescindido, isTrue);
      expect(cubit.state.calificado, isTrue);
    });
  });
}
