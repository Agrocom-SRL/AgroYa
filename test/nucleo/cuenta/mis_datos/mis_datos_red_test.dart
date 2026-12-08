// La lectura de «Mis datos» de cada app: una llamada a /api/cuenta/mis-datos
// y, si el servidor aún no la tiene (404), la lectura anterior.

import 'package:agroya/cliente/cuenta/data/mis_datos_red.dart';
import 'package:agroya/cliente/red/cliente_http.dart';
import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/presentation/mis_datos_cubit.dart';
import 'package:agroya/operador/cuenta/data/mis_datos_red.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _ApiFalso extends Mock implements ApiClient {}

Response<dynamic> _ok(Object? data) => Response<dynamic>(
  requestOptions: RequestOptions(path: '/x'),
  statusCode: 200,
  data: data,
);

void main() {
  late _ApiFalso api;
  setUp(() => api = _ApiFalso());

  test('cliente: una sola llamada a la lectura nueva', () async {
    when(() => api.get('/api/cuenta/mis-datos')).thenAnswer(
      (_) async => _ok({
        'datos': {
          'username': 'a',
          'nombre_completo': 'Ana Paz',
          'cliente': {'tipo': 'persona'},
        },
      }),
    );
    final m = await MisDatosClienteRed(ClienteHttp(api)).cargar();
    expect(m.grupos.last.titulo, 'Cliente');
    verifyNever(() => api.get('/api/auth/sesion'));
  });

  test('cliente: 404 cae a la lectura anterior', () async {
    when(
      () => api.get('/api/cuenta/mis-datos'),
    ).thenThrow(const ApiExcepcionServidor(404, {'message': 'no'}));
    when(() => api.get('/api/auth/sesion')).thenAnswer(
      (_) async => _ok({
        'usuario': {'name': 'Ana Paz', 'username': 'ana'},
      }),
    );
    when(() => api.get('/api/clientes/mi')).thenAnswer(
      (_) async => _ok({
        'cliente': {'tipo': 'persona', 'estado': 'aprobado'},
      }),
    );
    final m = await MisDatosClienteRed(ClienteHttp(api)).cargar();
    expect(m.grupos.first.datos.first.valor, 'Ana Paz');
  });

  test('operador: 404 cae a la lectura anterior', () async {
    when(
      () => api.get('/api/cuenta/mis-datos'),
    ).thenThrow(const ApiExcepcionServidor(404, null));
    when(() => api.get('/api/auth/sesion')).thenAnswer(
      (_) async => _ok({
        'usuario': {'name': 'Rodrigo', 'username': 'rod'},
      }),
    );
    when(() => api.get('/api/proveedores/mi')).thenAnswer(
      (_) async => _ok({
        'proveedor': {'tipo': 'propio', 'estado': 'aprobado'},
      }),
    );
    final m = await MisDatosProveedorRed(MarketplaceHttp(api)).cargar();
    expect(m.grupos.first.datos.first.valor, 'Rodrigo');
  });

  test('403 cuenta_en_eliminacion deja la fase propia', () async {
    when(() => api.get('/api/cuenta/mis-datos')).thenThrow(
      const ApiExcepcionServidor(403, {'codigo': 'cuenta_en_eliminacion'}),
    );
    final cubit = MisDatosCubit(MisDatosClienteRed(ClienteHttp(api)).cargar);
    await cubit.cargar();
    expect(cubit.state.fase, FaseMisDatos.enEliminacion);
  });
}
