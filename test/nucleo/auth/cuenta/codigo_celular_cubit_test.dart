import 'dart:async';

import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/codigo_celular_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Registrado extends VerificacionCodigoDemo {
  _Registrado(this.bitacora, {super.ahora});

  final List<String> bitacora;
  int confirmaciones = 0;

  @override
  Future<VerificacionIniciada> iniciar({
    required String telefono,
    required AppCuenta app,
  }) {
    bitacora.add('servidor');
    return super.iniciar(telefono: telefono, app: app);
  }

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) {
    confirmaciones++;
    return super.confirmar(verificacionId: verificacionId, codigo: codigo);
  }
}

class _Falla extends VerificacionCodigoDemo {
  _Falla(this.falla);

  final VerificacionCodigoFalla falla;

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) async => throw falla;
}

class _Lento extends VerificacionCodigoDemo {
  final puerta = Completer<void>();
  int llamadas = 0;

  @override
  Future<VerificacionIniciada> iniciar({
    required String telefono,
    required AppCuenta app,
  }) async {
    llamadas++;
    await puerta.future;
    return super.iniciar(telefono: telefono, app: app);
  }
}

class _ConfirmaLento extends VerificacionCodigoDemo {
  final puertas = <Completer<void>>[];

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) async {
    final puerta = Completer<void>();
    puertas.add(puerta);
    await puerta.future;
    return super.confirmar(verificacionId: verificacionId, codigo: codigo);
  }
}

class _ReenvioCorto extends VerificacionCodigoDemo {
  @override
  Future<VerificacionIniciada> iniciar({
    required String telefono,
    required AppCuenta app,
  }) async {
    final r = await super.iniciar(telefono: telefono, app: app);
    return VerificacionIniciada(
      verificacionId: r.verificacionId,
      expiraEn: r.expiraEn,
      reenviarEn: DateTime.now().add(const Duration(milliseconds: 60)),
    );
  }
}

/// Falla la red al confirmar o al reenviar mientras [sinRedAhora] sea `true`.
class _RedIntermitente extends VerificacionCodigoDemo {
  _RedIntermitente({super.ahora});

  bool sinRedAhora = false;
  int reenvios = 0;

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) async {
    if (sinRedAhora) throw const VerificacionSinConexion();
    return super.confirmar(verificacionId: verificacionId, codigo: codigo);
  }

  @override
  Future<VerificacionIniciada> reenviar({
    required String verificacionId,
    required String telefono,
    required AppCuenta app,
  }) async {
    reenvios++;
    if (sinRedAhora) throw const VerificacionSinConexion();
    return super.reenviar(
      verificacionId: verificacionId,
      telefono: telefono,
      app: app,
    );
  }
}

Future<void> _pausa() => Future<void>.delayed(Duration.zero);

void main() {
  late List<String> bitacora;
  late DateTime reloj;
  late _Registrado repo;
  late CodigoCelularCubit cubit;

  setUp(() {
    bitacora = [];
    reloj = DateTime(2026, 1, 1, 12);
    repo = _Registrado(bitacora, ahora: () => reloj);
    cubit = CodigoCelularCubit(repositorio: repo, ahora: () => reloj);
  });

  tearDown(() => cubit.close());

  Future<void> arrancar() => cubit.iniciar('70000000', AppCuenta.cliente);

  test('pide el código al servidor', () async {
    await arrancar();
    expect(bitacora, ['servidor']);
    expect(cubit.state.fase, FaseCodigoCelular.esperandoCodigo);
    expect(cubit.state.expiraEn, isNotNull);
    expect(cubit.state.reenviarEn, isNotNull);
  });

  test('guarda solo dígitos, máximo 6, y confirma una sola vez', () async {
    await arrancar();
    cubit.escribir('00a0');
    expect(cubit.state.codigo, '000');
    cubit.escribir('0000 0099');
    cubit.escribir('000000');
    await _pausa();
    await _pausa();
    expect(repo.confirmaciones, 1);
    expect(cubit.state.fase, FaseCodigoCelular.verificado);
    expect(cubit.state.token, isNotNull);
    expect(cubit.state.toString(), isNot(contains('demo-token')));
    expect(cubit.state.toString(), isNot(contains('000000')));
  });

  test(
    'código inválido conserva lo escrito y muestra error bajo el campo',
    () async {
      await arrancar();
      cubit.escribir('123456');
      await _pausa();
      await _pausa();
      expect(cubit.state.fase, FaseCodigoCelular.esperandoCodigo);
      expect(cubit.state.fallaCampo, FallaCampoCodigo.codigoInvalido);
      expect(cubit.state.codigo, '123456');
      cubit.escribir('12345');
      expect(cubit.state.fallaCampo, isNull);
    },
  );

  test(
    'el reenvío está deshabilitado antes de tiempo y se limpia al usarlo',
    () async {
      await arrancar();
      cubit.escribir('123');
      expect(cubit.state.puedeReenviar, isFalse);
      await cubit.reenviar();
      expect(cubit.state.codigo, '123');

      reloj = reloj.add(const Duration(seconds: 31));
      // El temporizador real no corre aquí: se rehabilita al reiniciar.
      await arrancar();
      reloj = reloj.add(const Duration(seconds: 31));
      final antes = cubit.state.reenviarEn;
      cubit.escribir('12');
      await cubit.reenviar();
      expect(cubit.state.fase, FaseCodigoCelular.esperandoCodigo);
      expect(cubit.state.codigo, '');
      expect(cubit.state.reenviarEn, isNot(antes));
    },
  );

  test('demasiados intentos expone la espera del servidor', () async {
    final c = CodigoCelularCubit(
      repositorio: _Falla(
        const VerificacionDemasiadosIntentos(Duration(seconds: 45)),
      ),
      ahora: () => reloj,
    );
    await c.iniciar('70000000', AppCuenta.cliente);
    c.escribir('111111');
    await _pausa();
    await _pausa();
    expect(c.state.fase, FaseCodigoCelular.esperaPorIntentos);
    expect(c.state.espera, const Duration(seconds: 45));
    expect(c.state.esperaHasta, reloj.add(const Duration(seconds: 45)));
    await c.close();
  });

  test('canal no disponible y sin conexión permiten reintentar', () async {
    final repoCaido = VerificacionCodigoDemo(canalCaido: true);
    final c = CodigoCelularCubit(repositorio: repoCaido);
    await c.iniciar('70000000', AppCuenta.proveedor);
    expect(c.state.fase, FaseCodigoCelular.canalNoDisponible);
    repoCaido.canalCaido = false;
    await c.reintentar();
    expect(c.state.fase, FaseCodigoCelular.esperandoCodigo);
    await c.close();

    final sinRed = VerificacionCodigoDemo(sinRed: true);
    final d = CodigoCelularCubit(repositorio: sinRed);
    await d.iniciar('70000000', AppCuenta.cliente);
    expect(d.state.fase, FaseCodigoCelular.sinConexion);
    sinRed.sinRed = false;
    await d.reintentar();
    expect(d.state.fase, FaseCodigoCelular.esperandoCodigo);
    await d.close();
  });

  test('error desconocido al confirmar da error genérico', () async {
    final c = CodigoCelularCubit(
      repositorio: _Falla(const VerificacionErrorDesconocido()),
    );
    await c.iniciar('70000000', AppCuenta.cliente);
    c.escribir('111111');
    await _pausa();
    await _pausa();
    expect(c.state.fase, FaseCodigoCelular.errorGenerico);
    await c.close();
  });

  test('tras fallar la red al confirmar, escribir vuelve al campo', () async {
    final red = _RedIntermitente(ahora: () => reloj)..sinRedAhora = true;
    final c = CodigoCelularCubit(repositorio: red, ahora: () => reloj);
    await c.iniciar('70000000', AppCuenta.cliente);
    c.escribir('000000');
    await _pausa();
    await _pausa();
    expect(c.state.fase, FaseCodigoCelular.sinConexion);
    expect(c.state.codigo, '000000');
    expect(c.state.editableEn(reloj), isTrue);
    red.sinRedAhora = false;
    c.escribir('00000');
    expect(c.state.fase, FaseCodigoCelular.esperandoCodigo);
    c.escribir('000000');
    expect(c.puedeVerificar, isTrue);
    await c.confirmar();
    expect(c.state.fase, FaseCodigoCelular.verificado);
    await c.close();
  });

  test('tras la falla de red el mismo código se reenvía a mano', () async {
    final red = _RedIntermitente(ahora: () => reloj)..sinRedAhora = true;
    final c = CodigoCelularCubit(repositorio: red, ahora: () => reloj);
    await c.iniciar('70000000', AppCuenta.cliente);
    c.escribir('000000');
    await _pausa();
    await _pausa();
    red.sinRedAhora = false;
    expect(c.puedeVerificar, isTrue);
    await c.confirmar();
    expect(c.state.fase, FaseCodigoCelular.verificado);
    await c.close();
  });

  test('el rechazado no se puede volver a enviar, ni tras editarlo', () async {
    await arrancar();
    cubit.escribir('123456');
    await _pausa();
    await _pausa();
    cubit.escribir('12345');
    cubit.escribir('123456');
    expect(cubit.puedeVerificar, isFalse);
    await cubit.confirmar();
    expect(repo.confirmaciones, 1);
  });

  test('con un código nuevo vuelve a confirmarse solo', () async {
    await arrancar();
    cubit.escribir('123456');
    await _pausa();
    await _pausa();
    reloj = reloj.add(const Duration(seconds: 31));
    await cubit.reenviar();
    expect(cubit.state.confirmacionManual, isFalse);
    cubit.escribir('000000');
    await _pausa();
    await _pausa();
    expect(repo.confirmaciones, 2);
  });

  test('la espera por intentos bloquea hasta que termina', () async {
    final c = CodigoCelularCubit(
      repositorio: _Falla(
        const VerificacionDemasiadosIntentos(Duration(seconds: 45)),
      ),
      ahora: () => reloj,
    );
    await c.iniciar('70000000', AppCuenta.cliente);
    c.escribir('111111');
    await _pausa();
    await _pausa();
    c.escribir('11111');
    expect(c.state.codigo, '111111');
    reloj = reloj.add(const Duration(seconds: 46));
    c.escribir('11111');
    expect(c.state.codigo, '11111');
    expect(c.state.fase, FaseCodigoCelular.esperandoCodigo);
    await c.close();
  });

  test('si el reenvío falla, «Reintentar» vuelve a reenviar', () async {
    final red = _RedIntermitente(ahora: () => reloj);
    final c = CodigoCelularCubit(repositorio: red, ahora: () => reloj);
    await c.iniciar('70000000', AppCuenta.cliente);
    reloj = reloj.add(const Duration(seconds: 31));
    red.sinRedAhora = true;
    await c.reenviar();
    expect(c.state.fase, FaseCodigoCelular.sinConexion);
    expect(c.state.hayVerificacion, isTrue);
    red.sinRedAhora = false;
    await c.reintentar();
    expect(red.reenvios, 2);
    expect(c.state.fase, FaseCodigoCelular.esperandoCodigo);
    expect(c.state.codigo, '');
    await c.close();
  });

  test('cambiar número vuelve al estado inicial', () async {
    await arrancar();
    cubit.escribir('12');
    cubit.cambiarNumero();
    expect(cubit.state.fase, FaseCodigoCelular.inicial);
    expect(cubit.state.codigo, '');
    expect(cubit.state.verificacionId, isNull);
  });

  test('close durante iniciar no deja emisiones ni llamadas nuevas', () async {
    final lento = _Lento();
    final c = CodigoCelularCubit(repositorio: lento);
    final f = c.iniciar('70000000', AppCuenta.cliente);
    await c.close();
    lento.puerta.complete();
    await f;
    expect(lento.llamadas, 1);
    c.escribir('123456');
    await c.reintentar();
    expect(c.isClosed, isTrue);
  });

  test('no reconfirma el mismo código rechazado', () async {
    await arrancar();
    cubit.escribir('123456');
    await _pausa();
    await _pausa();
    expect(repo.confirmaciones, 1);
    cubit.escribir('1234567');
    await _pausa();
    await _pausa();
    expect(repo.confirmaciones, 1);
    cubit.escribir('123457');
    await _pausa();
    expect(repo.confirmaciones, 1);
    expect(cubit.puedeVerificar, isTrue);
    await cubit.confirmar();
    expect(repo.confirmaciones, 2);
  });

  test('un código escrito mientras se envía se aplica después', () async {
    final lento = _Lento();
    final c = CodigoCelularCubit(repositorio: lento);
    final f = c.iniciar('70000000', AppCuenta.cliente);
    await _pausa();
    c.escribir('000000');
    await _pausa();
    expect(c.state.fase, FaseCodigoCelular.enviando);
    lento.puerta.complete();
    await f;
    await _pausa();
    await _pausa();
    expect(c.state.fase, FaseCodigoCelular.verificado);
    await c.close();
  });

  test('cambiar número descarta el código pendiente', () async {
    final lento = _Lento();
    final c = CodigoCelularCubit(repositorio: lento);
    final f = c.iniciar('70000000', AppCuenta.cliente);
    await _pausa();
    c.escribir('000000');
    await _pausa();
    c.cambiarNumero();
    await _pausa();
    lento.puerta.complete();
    await f;
    expect(c.state.fase, FaseCodigoCelular.inicial);
    await c.close();
  });

  test('tras código inválido el reenvío se recalcula con el reloj', () async {
    await arrancar();
    cubit.escribir('123456');
    reloj = reloj.add(const Duration(seconds: 31));
    await _pausa();
    await _pausa();
    expect(cubit.state.fallaCampo, FallaCampoCodigo.codigoInvalido);
    expect(cubit.state.puedeReenviar, isTrue);
  });

  test('iniciar y reenviar no hacen nada con el cubit cerrado', () async {
    await arrancar();
    await cubit.close();
    await cubit.iniciar('70000000', AppCuenta.cliente);
    await cubit.reenviar();
    expect(cubit.isClosed, isTrue);
  });

  test('tras reenviar se puede confirmar el mismo código otra vez', () async {
    await arrancar();
    cubit.escribir('123456');
    await _pausa();
    await _pausa();
    expect(repo.confirmaciones, 1);
    reloj = reloj.add(const Duration(seconds: 31));
    await cubit.reenviar();
    expect(cubit.state.fase, FaseCodigoCelular.esperandoCodigo);
    cubit.escribir('123456');
    await _pausa();
    await _pausa();
    expect(repo.confirmaciones, 2);
  });

  test('el temporizador habilita el reenvío al llegar la hora', () async {
    final c = CodigoCelularCubit(repositorio: _ReenvioCorto());
    await c.iniciar('70000000', AppCuenta.cliente);
    expect(c.state.puedeReenviar, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(c.state.puedeReenviar, isTrue);
    await c.close();
  });

  test('cambiar número con una confirmación en vuelo no duplica', () async {
    final lento = _ConfirmaLento();
    final c = CodigoCelularCubit(repositorio: lento);
    await c.iniciar('70000000', AppCuenta.cliente);
    c.escribir('000000');
    await _pausa();
    expect(lento.puertas, hasLength(1));
    c.cambiarNumero();
    await c.iniciar('70000001', AppCuenta.cliente);
    c.escribir('000000');
    await _pausa();
    expect(lento.puertas, hasLength(2));
    // La respuesta de la confirmación vieja no cambia el flujo nuevo...
    lento.puertas[0].complete();
    await _pausa();
    expect(c.state.fase, FaseCodigoCelular.verificando);
    // ...ni deja enviar una segunda confirmación del flujo nuevo.
    await c.confirmar();
    expect(lento.puertas, hasLength(2));
    lento.puertas[1].complete();
    await _pausa();
    await _pausa();
    expect(c.state.fase, FaseCodigoCelular.verificado);
    await c.close();
  });
}
