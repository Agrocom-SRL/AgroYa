import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AccesoDemo', () {
    late AccesoDemoCliente acceso;
    setUp(
      () => acceso = AccesoDemoCliente(
        AlmacenDemoCliente(),
        latencia: Duration.zero,
      ),
    );

    test('arranca sin sesión y sin presentación vista', () async {
      expect(await acceso.sesionActual(), isNull);
      expect(await acceso.onboardingVisto(), isFalse);
      await acceso.marcarOnboardingVisto();
      expect(await acceso.onboardingVisto(), isTrue);
    });

    test('entrar con el celular deja la sesión y cerrarla la borra', () async {
      final resultado = await acceso.entrarConCelular(
        const TokenDeVerificacion('token-demo'),
      );
      expect(resultado, isA<EntradaConCelularAbierta<SesionCliente>>());
      expect(await acceso.sesionActual(), AccesoDemoCliente.sesionDemo);
      await acceso.cerrarSesion();
      expect(await acceso.sesionActual(), isNull);
    });
  });
}
