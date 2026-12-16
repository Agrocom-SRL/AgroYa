// Acceso del cliente según el contrato de cuenta: sesión restringida por
// eliminación y renovación de la sesión al desbloquear con la biometría.

import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/data/acceso_red.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/acceso/presentation/arranque_cubit.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/auth/biometria.dart';
import 'package:agroya/nucleo/auth/bloqueo_biometrico.dart';
import 'package:agroya/nucleo/auth/bloqueo_biometrico_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';

class _Onboarding implements OnboardingStore {
  @override
  Future<bool> visto() async => true;

  @override
  Future<void> marcar() async {}
}

void main() {
  group('AccesoRed según el contrato de cuenta', () {
    late EntornoRed red;
    late AccesoRed acceso;

    setUp(() {
      red = EntornoRed(token: null);
      acceso = AccesoRed(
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
    late BiometriaFalsa biometria;
    late BloqueoBiometricoStoreEnMemoria store;
    late BloqueoBiometrico bloqueo;

    setUp(() {
      biometria = BiometriaFalsa();
      store = BloqueoBiometricoStoreEnMemoria();
      bloqueo = BloqueoBiometrico(biometria, store);
    });

    AccesoDemo demo() => AccesoDemo(
      AlmacenDemoCliente(),
      latencia: Duration.zero,
      onboardingVisto: true,
      sesionIniciada: true,
    );

    test('al desbloquear con la biometría renueva la sesión', () async {
      await store.guardar(true);
      var renovaciones = 0;
      final c = ArranqueCubit(
        demo(),
        bloqueo: bloqueo,
        l10n: AppLocalizationsEs(),
        renovarSesion: () async {
          renovaciones++;
          return true;
        },
      );
      await c.resolver();
      expect(renovaciones, 1);
      expect(c.state.etapa, EtapaArranque.dentro);
      await c.close();
    });

    test('cancelar la biometría no renueva nada', () async {
      await store.guardar(true);
      biometria.resultado = ResultadoBiometria.cancelado;
      var renovaciones = 0;
      final c = ArranqueCubit(
        demo(),
        bloqueo: bloqueo,
        l10n: AppLocalizationsEs(),
        renovarSesion: () async {
          renovaciones++;
          return true;
        },
      );
      await c.resolver();
      expect(renovaciones, 0);
      expect(c.state.etapa, EtapaArranque.bloqueada);
      await c.close();
    });

    test('una falla al renovar no impide entrar', () async {
      await store.guardar(true);
      final c = ArranqueCubit(
        demo(),
        bloqueo: bloqueo,
        l10n: AppLocalizationsEs(),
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
