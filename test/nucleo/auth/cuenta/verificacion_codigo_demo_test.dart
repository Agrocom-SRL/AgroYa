import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime reloj;
  late VerificacionCodigoDemo demo;

  setUp(() {
    reloj = DateTime(2026, 12, 14, 10);
    demo = VerificacionCodigoDemo(ahora: () => reloj);
  });

  Future<VerificacionIniciada> iniciar() =>
      demo.iniciar(telefono: '+59170000000', app: AppCuenta.cliente);

  test('acepta 000000 y entrega un token opaco', () async {
    final v = await iniciar();
    final t = await demo.confirmar(
      verificacionId: v.verificacionId,
      codigo: '000000',
    );
    expect(t.valor, isNotEmpty);
    expect(t.toString(), isNot(contains(t.valor)));
  });

  test('rechaza otro código', () async {
    final v = await iniciar();
    expect(
      demo.confirmar(verificacionId: v.verificacionId, codigo: '123456'),
      throwsA(isA<VerificacionCodigoInvalido>()),
    );
  });

  test('vence a los 10 minutos', () async {
    final v = await iniciar();
    expect(v.expiraEn, reloj.add(const Duration(minutes: 10)));
    reloj = reloj.add(const Duration(minutes: 10));
    expect(
      demo.confirmar(verificacionId: v.verificacionId, codigo: '000000'),
      throwsA(isA<VerificacionCodigoInvalido>()),
    );
  });

  test('reenviar antes de 30 s falla con la espera restante', () async {
    final v = await iniciar();
    expect(v.reenviarEn, reloj.add(const Duration(seconds: 30)));
    reloj = reloj.add(const Duration(seconds: 10));
    await expectLater(
      demo.reenviar(
        verificacionId: v.verificacionId,
        telefono: '+59170000000',
        app: AppCuenta.cliente,
      ),
      throwsA(
        isA<VerificacionDemasiadosIntentos>().having(
          (f) => f.espera,
          'espera',
          const Duration(seconds: 20),
        ),
      ),
    );
  });

  test('reenviar pasados 30 s renueva los plazos', () async {
    final v = await iniciar();
    reloj = reloj.add(const Duration(seconds: 30));
    final r = await demo.reenviar(
      verificacionId: v.verificacionId,
      telefono: '+59170000000',
      app: AppCuenta.cliente,
    );
    expect(r.verificacionId, v.verificacionId);
    expect(r.expiraEn, reloj.add(const Duration(minutes: 10)));
  });

  test('5 intentos por verificación; el sexto pide esperar', () async {
    final v = await iniciar();
    for (var i = 0; i < 5; i++) {
      await expectLater(
        demo.confirmar(verificacionId: v.verificacionId, codigo: '111111'),
        throwsA(isA<VerificacionCodigoInvalido>()),
      );
    }
    expect(
      demo.confirmar(verificacionId: v.verificacionId, codigo: '000000'),
      throwsA(isA<VerificacionDemasiadosIntentos>()),
    );
  });

  test('canal caído responde 503 en iniciar y reenviar', () async {
    demo.canalCaido = true;
    expect(iniciar(), throwsA(isA<VerificacionCanalNoDisponible>()));
    expect(
      demo.reenviar(
        verificacionId: 'x',
        telefono: '+59170000000',
        app: AppCuenta.cliente,
      ),
      throwsA(isA<VerificacionCanalNoDisponible>()),
    );
  });

  test('sin red falla en las tres operaciones', () async {
    demo.sinRed = true;
    expect(iniciar(), throwsA(isA<VerificacionSinConexion>()));
    expect(
      demo.confirmar(verificacionId: 'x', codigo: '000000'),
      throwsA(isA<VerificacionSinConexion>()),
    );
    expect(
      demo.reenviar(
        verificacionId: 'x',
        telefono: '+59170000000',
        app: AppCuenta.cliente,
      ),
      throwsA(isA<VerificacionSinConexion>()),
    );
  });
}
