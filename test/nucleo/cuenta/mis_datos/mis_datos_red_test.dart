// La lectura de «Mis datos» de cada app: una llamada a /api/cuenta/mis-datos.

import 'package:agroya/nucleo/cuenta/mis_datos/data/mis_datos_red.dart';
import 'package:agroya/cliente/red/fallas_http_cliente.dart';
import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/presentation/mis_datos_cubit.dart';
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
          'cliente': {'nombre': 'Ana Paz'},
        },
      }),
    );
    final m = await MisDatosRed(httpCliente(api)).cargar();
    expect(m.grupos.map((g) => g.titulo), ['Identidad', 'Contacto']);
    verifyNever(() => api.get('/api/auth/sesion'));
  });

  test('403 cuenta_en_eliminacion deja la fase propia', () async {
    when(() => api.get('/api/cuenta/mis-datos')).thenThrow(
      const ApiExcepcionServidor(403, {'codigo': 'cuenta_en_eliminacion'}),
    );
    final cubit = MisDatosCubit(MisDatosRed(httpCliente(api)).cargar);
    await cubit.cargar();
    expect(cubit.state.fase, FaseMisDatos.enEliminacion);
  });
}
