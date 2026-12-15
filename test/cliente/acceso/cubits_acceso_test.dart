import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/presentation/arranque_cubit.dart';
import 'package:agroya/cliente/acceso/presentation/onboarding_cubit.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../dobles_cliente.dart';

AccesoDemo _demo({bool visto = false, bool sesion = false}) => AccesoDemo(
  AlmacenDemoCliente(),
  latencia: Duration.zero,
  onboardingVisto: visto,
  sesionIniciada: sesion,
);

void main() {
  group('ArranqueCubit', () {
    blocTest<ArranqueCubit, ArranqueEstado>(
      'primer uso lleva a la presentación',
      build: () => ArranqueCubit(_demo()),
      act: (c) => c.resolver(),
      expect: () => const [
        ArranqueEstado(EtapaArranque.resolviendo),
        ArranqueEstado(EtapaArranque.onboarding),
      ],
    );

    blocTest<ArranqueCubit, ArranqueEstado>(
      'presentación vista y sin sesión lleva al acceso',
      build: () => ArranqueCubit(_demo(visto: true)),
      act: (c) => c.resolver(),
      skip: 1,
      expect: () => const [ArranqueEstado(EtapaArranque.acceso)],
    );

    blocTest<ArranqueCubit, ArranqueEstado>(
      'con sesión guardada entra directo y al cerrar vuelve al acceso',
      build: () => ArranqueCubit(_demo(visto: true, sesion: true)),
      act: (c) async {
        await c.resolver();
        await c.cerrarSesion();
      },
      skip: 1,
      expect: () => const [
        ArranqueEstado(EtapaArranque.dentro, sesion: AccesoDemo.sesionBase),
        ArranqueEstado(EtapaArranque.acceso),
      ],
    );

    blocTest<ArranqueCubit, ArranqueEstado>(
      'un fallo al leer el estado guardado queda como error reintentable',
      build: () => ArranqueCubit(AccesoQueFalla()),
      act: (c) async {
        await c.resolver();
        await c.resolver();
      },
      expect: () => const [
        ArranqueEstado(EtapaArranque.resolviendo),
        ArranqueEstado(EtapaArranque.error),
        ArranqueEstado(EtapaArranque.resolviendo),
        ArranqueEstado(EtapaArranque.acceso),
      ],
    );
  });

  group('OnboardingCubit', () {
    late AccesoDemo acceso;
    setUp(() => acceso = _demo());

    blocTest<OnboardingCubit, OnboardingEstado>(
      'avanza tres pasos y al terminar anota que ya se vio',
      build: () => OnboardingCubit(acceso),
      act: (c) async {
        await c.siguiente();
        await c.siguiente();
        await c.siguiente();
        await c.siguiente();
      },
      expect: () => const [
        OnboardingEstado(paso: 1),
        OnboardingEstado(paso: 2),
        OnboardingEstado(paso: 2, terminado: true),
      ],
      verify: (_) async => expect(await acceso.onboardingVisto(), isTrue),
    );

    blocTest<OnboardingCubit, OnboardingEstado>(
      'saltar termina desde el primer paso; anterior no baja de cero',
      build: () => OnboardingCubit(acceso),
      act: (c) async {
        c.anterior();
        await c.terminar();
      },
      expect: () => const [OnboardingEstado(terminado: true)],
    );
  });
}
