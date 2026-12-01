import 'package:agrocom_field/cliente/seguimiento/domain/seguimiento.dart';
import 'package:agrocom_field/cliente/seguimiento/domain/seguimiento_repositorio.dart';
import 'package:agrocom_field/cliente/seguimiento/presentation/chat_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

MensajeChat _m(int id) => MensajeChat(
  id: '$id',
  texto: 'Mensaje $id',
  creadoEn: DateTime(2026, 11, 24, 12, id),
  propio: false,
);

/// Solo responde a `mensajes`: las últimas líneas con `antes=0` y las viejas
/// con el cursor que dio la lectura anterior.
class _Historial implements SeguimientoRepositorio {
  final pedidos = <String?>[];

  @override
  Future<PaginaMensajes> mensajes(
    String solicitudId, {
    String? despues,
    String? antes,
  }) async {
    pedidos.add(antes);
    if (antes == '0') {
      return PaginaMensajes(
        mensajes: [_m(5), _m(6)],
        cursor: '6',
        cursorAntes: '5',
      );
    }
    return PaginaMensajes(mensajes: [_m(3), _m(4)], cursorAntes: null);
  }

  @override
  Future<void> marcarLeidos(String solicitudId, String cursor) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'cargarAnteriores antepone los más viejos y termina sin cursor',
    () async {
      final repo = _Historial();
      final cubit = ChatCubit(
        repositorio: repo,
        solicitudId: '5',
        intervalo: null,
      );
      await cubit.cargar();
      expect(cubit.state.mensajes.map((m) => m.id), ['5', '6']);
      expect(cubit.state.cursorAntes, '5');

      await cubit.cargarAnteriores();
      expect(cubit.state.mensajes.map((m) => m.id), ['3', '4', '5', '6']);
      expect(cubit.state.cursorAntes, isNull);
      expect(repo.pedidos, ['0', '5']);

      // Sin más viejos no vuelve a pedir.
      await cubit.cargarAnteriores();
      expect(repo.pedidos, hasLength(2));
      await cubit.close();
    },
  );
}
