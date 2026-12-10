// Registro con el `token_de_verificacion` del celular verificado por WhatsApp
// (ADR 0071), en las dos apps: el token viaja en el cuerpo, el
// `422 token_de_verificacion_invalido` y `verificacion_de_telefono_requerida`
// devuelven al paso de verificación, y el login acepta el celular.

import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/data/acceso_red.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart' as c;
import 'package:agroya/cliente/acceso/presentation/registro_cliente_cubit.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/acceso/data/acceso_proveedor_red.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart' as o;
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';

class _Onboarding implements OnboardingStore {
  @override
  Future<bool> visto() async => true;

  @override
  Future<void> marcar() async {}
}

const _aceptacion = AceptacionLegal(
  terminosVersion: '2026-2',
  privacidadVersion: '2026-1',
);

c.DatosRegistroCliente _cliente({String? token = 'tok-wa'}) =>
    c.DatosRegistroCliente(
      nombre: 'Rosa Condori',
      telefono: '+59170012345',
      usuario: 'rosa.c',
      contrasena: 'abcd',
      correo: 'rosa@example.com',
      aceptacion: _aceptacion,
      tokenDeVerificacion: token,
    );

o.DatosPersona _persona({String? token = 'tok-wa'}) => o.DatosPersona(
  nombres: 'Carlos',
  apellidos: 'Mamani',
  documentoIdentidad: '1234567',
  fechaNacimiento: DateTime(1990, 5, 1),
  telefono: '+59170012345',
  usuario: 'carlos.m',
  contrasena: 'abcd',
  correo: 'carlos@example.com',
  aceptacion: _aceptacion,
  tokenDeVerificacion: token,
);

const _errorToken = {
  'message': 'El teléfono no está verificado.',
  'codigo': 'token_de_verificacion_invalido',
};

void main() {
  group('cliente', () {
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
    });

    test('envía el token de verificación en el registro', () async {
      red.servidor.responder('POST', '/api/clientes/registro', codigo: 201);
      red.servidor.responder('POST', '/api/auth/token', codigo: 500);
      await expectLater(
        acceso.registrar(_cliente()),
        throwsA(isA<c.AccesoExcepcion>()),
      );
      final enviado = Map<String, dynamic>.from(
        red.servidor.de('POST', '/api/clientes/registro').single.cuerpo! as Map,
      );
      expect(enviado['token_de_verificacion'], 'tok-wa');
    });

    test('sin token no manda el campo', () async {
      red.servidor.responder('POST', '/api/clientes/registro', codigo: 201);
      red.servidor.responder('POST', '/api/auth/token', codigo: 500);
      await expectLater(
        acceso.registrar(_cliente(token: null)),
        throwsA(isA<c.AccesoExcepcion>()),
      );
      final enviado = Map<String, dynamic>.from(
        red.servidor.de('POST', '/api/clientes/registro').single.cuerpo! as Map,
      );
      expect(enviado.containsKey('token_de_verificacion'), isFalse);
    });

    for (final codigo in [
      'token_de_verificacion_invalido',
      'verificacion_de_telefono_requerida',
    ]) {
      test('422 $codigo vuelve a verificar el celular', () async {
        red.servidor.responder(
          'POST',
          '/api/clientes/registro',
          codigo: 422,
          cuerpo: {'message': 'x', 'codigo': codigo},
        );
        await expectLater(
          acceso.registrar(_cliente()),
          throwsA(
            isA<c.AccesoExcepcion>().having(
              (e) => e.motivo,
              'motivo',
              c.MotivoFalloAcceso.verificacionDeTelefono,
            ),
          ),
        );
        expect(red.servidor.de('POST', '/api/auth/token'), isEmpty);
      });
    }

    test('el login manda el celular como username', () async {
      red.servidor.responder('POST', '/api/auth/token', codigo: 500);
      await expectLater(
        acceso.iniciarSesion(usuario: ' +591 700-12345 ', contrasena: 'abcd'),
        throwsA(isA<c.AccesoExcepcion>()),
      );
      final enviado = Map<String, dynamic>.from(
        red.servidor.de('POST', '/api/auth/token').single.cuerpo! as Map,
      );
      expect(enviado['username'], '+591 700-12345');
    });
  });

  test('el cubit deja el motivo para volver a verificar', () async {
    final cubit = RegistroClienteCubit(
      AccesoDemo(AlmacenDemoCliente(), latencia: Duration.zero),
    );
    addTearDown(cubit.close);
    await cubit.enviar(_cliente(token: AccesoDemo.tokenVencido));
    expect(cubit.state.fallo, c.MotivoFalloAcceso.verificacionDeTelefono);
    expect(cubit.state.enviando, isFalse);
  });

  group('operador', () {
    late EntornoRed red;
    late AccesoProveedorRed acceso;

    setUp(() {
      red = EntornoRed(token: null);
      acceso = AccesoProveedorRed(
        api: red.api,
        tokenStore: red.tokens,
        dispositivoStore: DispositivoFijo(),
        rolesPreferidos: const ['proveedor', 'operador'],
        nombreDispositivo: 'Agrocom Operador',
      );
    });

    test('envía el token de verificación en el registro', () async {
      red.servidor.responder('POST', '/api/proveedores/registro', codigo: 201);
      await acceso.registrar(_persona());
      final enviado = Map<String, dynamic>.from(
        red.servidor.de('POST', '/api/proveedores/registro').single.cuerpo!
            as Map,
      );
      expect(enviado['token_de_verificacion'], 'tok-wa');
    });

    test('422 token inválido vuelve a verificar el celular', () async {
      red.servidor.responder(
        'POST',
        '/api/proveedores/registro',
        codigo: 422,
        cuerpo: _errorToken,
      );
      await expectLater(
        acceso.registrar(_persona()),
        throwsA(
          isA<o.AccesoProveedorExcepcion>().having(
            (e) => e.motivo,
            'motivo',
            o.MotivoFalloAcceso.verificacionDeTelefono,
          ),
        ),
      );
    });
  });
}
