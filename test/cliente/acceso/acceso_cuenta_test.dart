// Acceso del cliente según el contrato de cuenta: sesión restringida por
// eliminación y renovación de la sesión al abrir con sesión guardada.

import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/data/acceso_red.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/arranque_cubit.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';
import 'package:agroya/nucleo/auth/acceso/data/onboarding_store.dart';

class _Onboarding implements OnboardingStore {
  @override
  Future<bool> visto() async => true;

  @override
  Future<void> marcar() async {}
}

void main() {
  group('AccesoRedCliente según el contrato de cuenta', () {
    late EntornoRed red;
    late AccesoRedCliente acceso;

    setUp(() {
      red = EntornoRed(token: null);
      acceso = AccesoRedCliente(
        api: red.api,
        tokenStore: red.tokens,
        dispositivoStore: DispositivoFijo(),
        onboarding: _Onboarding(),
      );
      red.servidor.responder('DELETE', '/api/auth/token', codigo: 204);
    });

    test('al abrir con la sesión restringida no descarta el token', () async {
      red.tokens.token = 'tok-1';
      red.servidor.responder(
        'GET',
        '/api/auth/sesion',
        codigo: 403,
        cuerpo: {'message': 'x', 'codigo': 'cuenta_en_eliminacion'},
      );
      final s = await acceso.sesionActual();
      expect(s?.enEliminacion, isTrue);
      expect(red.tokens.token, 'tok-1');
    });
  });

  group('ArranqueCubit', () {
    AccesoDemoCliente demo({bool sesionIniciada = true}) => AccesoDemoCliente(
      AlmacenDemoCliente(),
      latencia: Duration.zero,
      onboardingVisto: true,
      sesionIniciada: sesionIniciada,
    );

    test('con sesión guardada entra directo y renueva la sesión', () async {
      var renovaciones = 0;
      final c = ArranqueCubit(
        demo(),
        renovarSesion: () async {
          renovaciones++;
          return true;
        },
      );
      await c.resolver();
      expect(c.state.etapa, EtapaArranque.dentro);
      expect(renovaciones, 1);
      await c.close();
    });

    test('sin sesión guardada no renueva nada', () async {
      var renovaciones = 0;
      final c = ArranqueCubit(
        demo(sesionIniciada: false),
        renovarSesion: () async {
          renovaciones++;
          return true;
        },
      );
      await c.resolver();
      expect(c.state.etapa, EtapaArranque.acceso);
      expect(renovaciones, 0);
      await c.close();
    });

    test('una falla al renovar no impide entrar', () async {
      final c = ArranqueCubit(
        demo(),
        renovarSesion: () async => throw StateError('sin red'),
      );
      await c.resolver();
      expect(c.state.etapa, EtapaArranque.dentro);
      await c.close();
    });

    test('una sesión en eliminación va a su pantalla, no a la app', () async {
      final c = ArranqueCubit(demo());
      c.sesionIniciada(
        const SesionCliente(
          nombre: 'Rosa',
          usuario: 'rosa.c',
          enEliminacion: true,
        ),
      );
      expect(c.state.etapa, EtapaArranque.enEliminacion);
      await c.close();
    });
  });
}
