// Cubit de los métodos de recuperación que ofrece el servidor.

import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/metodos_recuperacion_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empieza cargando y publica lo que llega', () async {
    final cubit = MetodosRecuperacionCubit(
      CuentaSeguridadDemo(metodosDeRecuperacionDemo: [CanalCodigo.correo]),
    );
    expect(cubit.state.etapa, EtapaMetodos.cargando);
    await cubit.cargar();
    expect(cubit.state.etapa, EtapaMetodos.listo);
    expect(cubit.state.metodos, [CanalCodigo.correo]);
    expect(cubit.state.sinMetodos, isFalse);
    await cubit.close();
  });

  test('una lista vacía es el estado sin métodos', () async {
    final cubit = MetodosRecuperacionCubit(
      CuentaSeguridadDemo(metodosDeRecuperacionDemo: const []),
    );
    await cubit.cargar();
    expect(cubit.state.sinMetodos, isTrue);
    await cubit.close();
  });

  test('una falla queda en el estado y reintentar la limpia', () async {
    final repo = CuentaSeguridadDemo(fallaMetodos: const CuentaSinConexion());
    final cubit = MetodosRecuperacionCubit(repo);
    await cubit.cargar();
    expect(cubit.state.etapa, EtapaMetodos.falla);
    expect(cubit.state.falla, isA<CuentaSinConexion>());
    expect(cubit.state.metodos, isEmpty);
    await cubit.close();
  });
}
