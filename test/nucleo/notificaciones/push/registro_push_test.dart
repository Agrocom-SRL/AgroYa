import 'dart:async';

import 'package:agroya/nucleo/notificaciones/domain/fuente_token_push.dart';
import 'package:agroya/nucleo/notificaciones/push/dispositivos_push_repositorio.dart';
import 'package:agroya/nucleo/notificaciones/push/registro_push.dart';
import 'package:flutter_test/flutter_test.dart';

class _FuenteFalsa implements FuenteTokenPush {
  _FuenteFalsa({this.token, this.configurada = true, this.falla});

  String? token;
  Object? falla;
  int consultas = 0;
  final control = StreamController<String>.broadcast();

  @override
  bool configurada;

  @override
  Future<String?> obtenerToken() async {
    consultas++;
    if (falla != null) throw falla!;
    return token;
  }

  @override
  Stream<String> get renovaciones => control.stream;

  @override
  Future<bool> pedirPermiso() async => true;
}

class _DispositivosFalso implements DispositivosPushRepositorio {
  final registrados = <String>[];
  int retiros = 0;
  Object? fallaAlRegistrar;

  @override
  Future<void> registrar(String token, PlataformaPush plataforma) async {
    if (fallaAlRegistrar != null) throw fallaAlRegistrar!;
    registrados.add('$token/${plataforma.name}');
  }

  @override
  Future<void> retirar() async => retiros++;
}

void main() {
  late _DispositivosFalso dispositivos;

  RegistroPush registro(FuenteTokenPush fuente) => RegistroPush(
    fuente: fuente,
    dispositivos: dispositivos,
    plataforma: PlataformaPush.android,
  );

  setUp(() => dispositivos = _DispositivosFalso());

  test('registra el token al iniciar sesión', () async {
    await registro(_FuenteFalsa(token: 'tok-1')).alIniciarSesion();

    expect(dispositivos.registrados, ['tok-1/android']);
  });

  test('vuelve a registrar cuando el token se renueva', () async {
    final fuente = _FuenteFalsa(token: 'tok-1');
    await registro(fuente).alIniciarSesion();

    fuente.control.add('tok-2');
    await pumpEventQueue();

    expect(dispositivos.registrados, ['tok-1/android', 'tok-2/android']);
  });

  test('sin configuración no pide token ni registra nada', () async {
    final fuente = _FuenteFalsa(token: 'tok-1', configurada: false);
    await registro(fuente).alIniciarSesion();

    expect(fuente.consultas, 0);
    expect(fuente.control.hasListener, isFalse);
    expect(dispositivos.registrados, isEmpty);
  });

  test('con la fuente nula no registra nada', () async {
    await registro(const FuenteTokenPushNula()).alIniciarSesion();

    expect(dispositivos.registrados, isEmpty);
  });

  test('al cerrar sesión retira el token y deja de escuchar', () async {
    final fuente = _FuenteFalsa(token: 'tok-1');
    final r = registro(fuente);
    await r.alIniciarSesion();

    await r.alCerrarSesion();
    fuente.control.add('tok-2');
    await pumpEventQueue();

    expect(dispositivos.retiros, 1);
    expect(fuente.control.hasListener, isFalse);
    expect(dispositivos.registrados, ['tok-1/android']);
  });

  test('un fallo de red al registrar no rompe el inicio de sesión', () async {
    dispositivos.fallaAlRegistrar = StateError('sin red');
    final fuente = _FuenteFalsa(token: 'tok-1');

    await expectLater(registro(fuente).alIniciarSesion(), completes);

    // Y la renovación siguiente vuelve a intentarlo.
    dispositivos.fallaAlRegistrar = null;
    fuente.control.add('tok-2');
    await pumpEventQueue();
    expect(dispositivos.registrados, ['tok-2/android']);
  });

  test('un fallo al obtener el token no rompe el inicio de sesión', () async {
    final fuente = _FuenteFalsa(falla: StateError('sin servicio'));

    await expectLater(registro(fuente).alIniciarSesion(), completes);
    expect(dispositivos.registrados, isEmpty);
  });

  test('iniciar dos veces no duplica la escucha de renovaciones', () async {
    final fuente = _FuenteFalsa(token: 'tok-1');
    final r = registro(fuente);
    await r.alIniciarSesion();
    await r.alIniciarSesion();

    fuente.control.add('tok-2');
    await pumpEventQueue();

    expect(dispositivos.registrados.where((t) => t == 'tok-2/android'), [
      'tok-2/android',
    ]);
  });
}
