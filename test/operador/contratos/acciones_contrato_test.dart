// El cubit del contrato solo recuerda que la hoja de «Rescindir trabajo» o la
// pantalla de calificar ya terminaron con el servidor. Las llamadas viven en
// `test/nucleo/trabajo/` y `test/operador/calificar_cliente/`.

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
