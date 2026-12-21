import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/arranque_cubit.dart';
import 'package:agroya/nucleo/auth/onboarding/onboarding_cubit.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../dobles_cliente.dart';

AccesoDemoCliente _demo({bool visto = false, bool sesion = false}) =>
    AccesoDemoCliente(
      AlmacenDemoCliente(),
      latencia: Duration.zero,
      onboardingVisto: visto,
      sesionIniciada: sesion,
    );

void main() {
  group('ArranqueCubit', () {
    blocTest<ArranqueCubit<SesionCliente>, ArranqueEstado<SesionCliente>>(
      'primer uso lleva a la presentación',
      build: () => ArranqueCubit<SesionCliente>(_demo()),
      act: (c) => c.resolver(),
      expect: () => const [
        ArranqueEstado(EtapaArranque.resolviendo),
        ArranqueEstado(EtapaArranque.onboarding),
      ],
    );

    blocTest<ArranqueCubit<SesionCliente>, ArranqueEstado<SesionCliente>>(
      'presentación vista y sin sesión lleva al acceso',
      build: () => ArranqueCubit<SesionCliente>(_demo(visto: true)),
      act: (c) => c.resolver(),
      skip: 1,
      expect: () => const [ArranqueEstado(EtapaArranque.acceso)],
    );

    blocTest<ArranqueCubit<SesionCliente>, ArranqueEstado<SesionCliente>>(
      'con sesión guardada entra directo y al cerrar vuelve al acceso',
      build: () =>
          ArranqueCubit<SesionCliente>(_demo(visto: true, sesion: true)),
      act: (c) async {
        await c.resolver();
        await c.cerrarSesion();
      },
      skip: 1,
      expect: () => const [
        ArranqueEstado(
          EtapaArranque.dentro,
          sesion: AccesoDemoCliente.sesionDemo,
        ),
        ArranqueEstado(EtapaArranque.acceso),
      ],
    );

    blocTest<ArranqueCubit<SesionCliente>, ArranqueEstado<SesionCliente>>(
      'un fallo al leer el estado guardado queda como error reintentable',
      build: () => ArranqueCubit<SesionCliente>(AccesoQueFalla()),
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
    late AccesoDemoCliente acceso;
    setUp(() => acceso = _demo());

    blocTest<OnboardingCubit, OnboardingEstado>(
      'avanza tres pasos y al terminar anota que ya se vio',
      build: () =>
          OnboardingCubit(pasos: 3, marcarVisto: acceso.marcarOnboardingVisto),
      act: (c) async {
        await c.siguiente();
        await c.siguiente();
        await c.siguiente();
        await c.siguiente();
      },
      expect: () => const [
        OnboardingEstado(pasos: 3, paso: 1),
        OnboardingEstado(pasos: 3, paso: 2),
        OnboardingEstado(pasos: 3, paso: 2, terminado: true),
      ],
      verify: (_) async => expect(await acceso.onboardingVisto(), isTrue),
    );

    blocTest<OnboardingCubit, OnboardingEstado>(
      'saltar termina desde el primer paso; anterior no baja de cero',
      build: () =>
          OnboardingCubit(pasos: 3, marcarVisto: acceso.marcarOnboardingVisto),
      act: (c) async {
        c.anterior();
        await c.terminar();
      },
      expect: () => const [OnboardingEstado(pasos: 3, terminado: true)],
    );
  });
}
