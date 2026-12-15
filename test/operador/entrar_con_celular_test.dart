// Capa de datos de la entrada del operador con el celular verificado (ADR
// 0045, etapa 2): `POST /api/sesion/por-celular` con `app: proveedor`.

import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/operador/acceso/data/acceso_proveedor_red.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:flutter_test/flutter_test.dart';

import '../cliente/red/dobles_red.dart';

const _ruta = '/api/sesion/por-celular';
const _token = TokenDeVerificacion('tok-ficticio-0001');

Map<String, dynamic> _ok({String rol = 'proveedor'}) => {
  'token': '8|ficticio-sesion',
  'token_type': 'Bearer',
  'usuario': {'id': 1, 'name': 'Rosa Ejemplo', 'username': null},
  'rol': {'id': 2, 'name': rol},
  'dispositivo': {'id': 9, 'uuid': '11111111-1111-4111-8111-111111111111'},
  'eliminacion': null,
  'legal_pendiente': null,
  'falta': <String>[],
};

void main() {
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

  test(
    '200: envía el cuerpo exacto, guarda el token y abre la sesión',
    () async {
      red.servidor.responder('POST', _ruta, cuerpo: _ok());
      final r = await acceso.entrarConCelular(_token);

      expect(red.servidor.de('POST', _ruta).single.cuerpo, {
        'token_de_verificacion': 'tok-ficticio-0001',
        'app': 'proveedor',
        'uuid_dispositivo': '11111111-1111-4111-8111-111111111111',
        'nombre_dispositivo': 'Agrocom Operador',
      });
      final abierta = r as EntradaConCelularAbierta<SesionProveedor>;
      expect(abierta.sesion.nombre, 'Rosa Ejemplo');
      expect(abierta.sesion.rol, 'proveedor');
      expect(abierta.sesion.enEliminacion, isFalse);
      expect(abierta.falta, isEmpty);
      expect(red.tokens.token, '8|ficticio-sesion');
    },
  );

  test(
    '200 con un rol de otra app: cuenta ajena y no guarda el token',
    () async {
      red.servidor.responder('POST', _ruta, cuerpo: _ok(rol: 'cliente'));
      final r = await acceso.entrarConCelular(_token);
      expect(
        (r as EntradaConCelularFallida<SesionProveedor>).motivo,
        MotivoFallaEntradaConCelular.cuentaAjena,
      );
      expect(red.tokens.token, isNull);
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
    expect(r, isA<EntradaConCelularSinCuenta<SesionProveedor>>());
    expect(red.tokens.token, isNull);
  });

  test('409 rol_dispositivo_requerido: repite con el rol preferido', () async {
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
              {'id': 4, 'name': 'operador'},
              {'id': 2, 'name': 'proveedor'},
            ],
          },
        ),
        (200, _ok()),
      ],
    );
    final r = await acceso.entrarConCelular(_token);
    final pedidos = red.servidor.de('POST', _ruta).toList();
    expect(pedidos, hasLength(2));
    expect((pedidos.last.cuerpo as Map)['role_id'], 2);
    expect(r, isA<EntradaConCelularAbierta<SesionProveedor>>());
  });

  test(
    '409 rol_dispositivo_requerido sin rol de esta app: cuenta ajena',
    () async {
      red.servidor.responder(
        'POST',
        _ruta,
        codigo: 409,
        cuerpo: {
          'message': 'Elige rol',
          'codigo': 'rol_dispositivo_requerido',
          'roles': [
            {'id': 3, 'name': 'cliente'},
          ],
        },
      );
      final r = await acceso.entrarConCelular(_token);
      expect(
        (r as EntradaConCelularFallida<SesionProveedor>).motivo,
        MotivoFallaEntradaConCelular.cuentaAjena,
      );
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
      (r as EntradaConCelularFallida<SesionProveedor>).motivo,
      MotivoFallaEntradaConCelular.tokenInvalido,
    );
    expect(red.tokens.token, isNull);
  });

  test('sin red: sin conexión', () async {
    red.servidor.sinRed = true;
    final r = await acceso.entrarConCelular(_token);
    expect(
      (r as EntradaConCelularFallida).motivo,
      MotivoFallaEntradaConCelular.sinConexion,
    );
  });
}
