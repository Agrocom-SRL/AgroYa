// Capa de datos de la entrada del cliente con el celular verificado (ADR 0045,
// etapa 2): `POST /api/sesion/por-celular`.

import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/data/acceso_red.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';
import 'package:agroya/nucleo/auth/acceso/data/acceso_demo.dart';
import 'package:agroya/nucleo/auth/acceso/data/onboarding_store.dart';

const _ruta = '/api/sesion/por-celular';
const _token = TokenDeVerificacion('tok-ficticio-0001');

class _Onboarding implements OnboardingStore {
  @override
  Future<bool> visto() async => true;

  @override
  Future<void> marcar() async {}
}

Map<String, dynamic> _ok() => {
  'token': '7|ficticio-sesion',
  'token_type': 'Bearer',
  'usuario': {'id': 1, 'name': 'Rosa Ejemplo', 'username': null},
  'rol': {'id': 3, 'name': 'cliente'},
  'dispositivo': {'id': 9, 'uuid': '11111111-1111-4111-8111-111111111111'},
  'eliminacion': null,
  'legal_pendiente': null,
  'falta': ['correo'],
};

void main() {
  group('red', () {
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
    });

    void sesion() {
      red.servidor.responder(
        'GET',
        '/api/auth/sesion',
        cuerpo: {
          'usuario': {'name': 'Rosa Ejemplo', 'username': null},
        },
      );
      red.servidor.responder(
        'GET',
        '/api/clientes/mi',
        cuerpo: {
          'cliente': {'tipo': 'persona', 'telefono': '+591 70000000'},
        },
      );
    }

    test(
      '200: envía el cuerpo exacto, guarda el token y abre la sesión',
      () async {
        red.servidor.responder('POST', _ruta, cuerpo: _ok());
        sesion();
        final r = await acceso.entrarConCelular(_token);

        expect(red.servidor.de('POST', _ruta).single.cuerpo, {
          'token_de_verificacion': 'tok-ficticio-0001',
          'app': 'cliente',
          'uuid_dispositivo': '11111111-1111-4111-8111-111111111111',
          'nombre_dispositivo': 'AgroYa cliente',
        });
        final abierta = r as EntradaConCelularAbierta<SesionCliente>;
        expect(abierta.sesion.nombre, 'Rosa Ejemplo');
        expect(abierta.sesion.telefono, '+591 70000000');
        expect(abierta.falta, ['correo']);
        expect(red.tokens.token, '7|ficticio-sesion');
      },
    );

    test('404 sin_cuenta: no guarda nada y sigue al registro', () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: 404,
        cuerpo: {'message': 'Sin cuenta', 'codigo': 'sin_cuenta'},
      );
      final r = await acceso.entrarConCelular(_token);
      expect(r, isA<EntradaConCelularSinCuenta<SesionCliente>>());
      expect(red.tokens.token, isNull);
    });

    test(
      '409 rol_dispositivo_requerido: repite con el rol de cliente',
      () async {
        red.servidor.responder(
          'POST',
          _ruta,
          secuencia: [
            (
              409,
              {
                'message': 'Elige rol',
                'codigo': 'rol_dispositivo_requerido',
                'roles': [
                  {'id': 2, 'name': 'proveedor'},
                  {'id': 3, 'name': 'cliente'},
                ],
              },
            ),
            (200, _ok()),
          ],
        );
        sesion();
        final r = await acceso.entrarConCelular(_token);
        final pedidos = red.servidor.de('POST', _ruta).toList();
        expect(pedidos, hasLength(2));
        expect((pedidos.last.cuerpo as Map)['role_id'], 3);
        expect(r, isA<EntradaConCelularAbierta<SesionCliente>>());
      },
    );

    test(
      '409 rol_dispositivo_requerido sin rol de cliente: cuenta ajena',
      () async {
        red.servidor.responder(
          'POST',
          _ruta,
          codigo: 409,
          cuerpo: {
            'message': 'Elige rol',
            'codigo': 'rol_dispositivo_requerido',
            'roles': [
              {'id': 2, 'name': 'proveedor'},
            ],
          },
        );
        final r = await acceso.entrarConCelular(_token);
        expect(
          (r as EntradaConCelularFallida<SesionCliente>).motivo,
          MotivoFallaEntradaConCelular.cuentaAjena,
        );
        expect(red.servidor.de('POST', _ruta), hasLength(1));
      },
    );

    test('422 token_de_verificacion_invalido: token inválido', () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: 422,
        cuerpo: {
          'message': 'Verifica de nuevo',
          'codigo': 'token_de_verificacion_invalido',
        },
      );
      final r = await acceso.entrarConCelular(_token);
      expect(
        (r as EntradaConCelularFallida<SesionCliente>).motivo,
        MotivoFallaEntradaConCelular.tokenInvalido,
      );
      expect(red.tokens.token, isNull);
    });

    test('403, 409 en conflicto y 503 se traducen a su motivo', () async {
      for (final (codigo, cuerpo, motivo) in [
        (
          403,
          'cuenta_deshabilitada',
          MotivoFallaEntradaConCelular.cuentaDeshabilitada,
        ),
        (
          409,
          'telefono_en_conflicto',
          MotivoFallaEntradaConCelular.telefonoEnConflicto,
        ),
        (503, 'canal_no_disponible', MotivoFallaEntradaConCelular.noDisponible),
      ]) {
        red.servidor.responder(
          'POST',
          _ruta,
          codigo: codigo,
          cuerpo: {'message': 'x', 'codigo': cuerpo},
        );
        final r = await acceso.entrarConCelular(_token);
        expect((r as EntradaConCelularFallida).motivo, motivo);
      }
    });

    test('sin red: sin conexión', () async {
      red.servidor.sinRed = true;
      final r = await acceso.entrarConCelular(_token);
      expect(
        (r as EntradaConCelularFallida).motivo,
        MotivoFallaEntradaConCelular.sinConexion,
      );
    });
  });

  group('demo', () {
    test('un token entra y el de sin cuenta sigue al registro', () async {
      final demo = AccesoDemoCliente(
        AlmacenDemoCliente(),
        latencia: Duration.zero,
      );
      expect(
        await demo.entrarConCelular(
          const TokenDeVerificacion(AccesoDemo.tokenSinCuentaDemo),
        ),
        isA<EntradaConCelularSinCuenta<SesionCliente>>(),
      );
      final r = await demo.entrarConCelular(_token);
      expect(
        (r as EntradaConCelularAbierta<SesionCliente>).sesion,
        AccesoDemoCliente.sesionDemo,
      );
      expect(await demo.sesionActual(), AccesoDemoCliente.sesionDemo);
    });
  });
}
