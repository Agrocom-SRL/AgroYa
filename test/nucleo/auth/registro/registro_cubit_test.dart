import 'dart:async';

import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/auth/registro/presentation/registro_cubit.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:flutter_test/flutter_test.dart';

class _Acceso implements AccesoCliente {
  Object? falla;
  Completer<void>? puerta;
  int llamadas = 0;
  DatosRegistroConCelular? ultimo;

  @override
  Future<RegistroClienteResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    llamadas++;
    ultimo = datos;
    await puerta?.future;
    final f = falla;
    if (f != null) throw f;
    return const RegistroClienteResultado(
      sesion: SesionCliente(nombre: 'Ana Pérez', usuario: ''),
      siguiente: [
        PasoPendienteRegistro.documento,
        PasoPendienteRegistro.correo,
      ],
    );
  }

  @override
  noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Legal implements LegalRepositorio {
  Object? falla;
  @override
  Future<VersionesLegales> vigentes() async {
    if (falla != null) throw falla!;
    return LegalDemo.vigentesDemo;
  }
}

class _Store implements PrerregistroStore {
  bool lanza = false;
  Prerregistro? valor;
  int borrados = 0;
  @override
  Future<void> guardar({
    required String nombre,
    required String apellido,
  }) async => valor = Prerregistro(
    nombre: nombre.trim(),
    apellido: apellido.trim(),
    telefono: valor?.telefono ?? '',
  );
  @override
  Future<Prerregistro?> leer() async {
    if (lanza) throw StateError('x');
    return valor;
  }

  @override
  Future<void> borrar() async {
    if (lanza) throw StateError('x');
    valor = null;
    borrados++;
  }

  @override
  Future<void> guardarTelefono(String telefono) async {
    final v = valor;
    if (v == null) return;
    valor = Prerregistro(
      nombre: v.nombre,
      apellido: v.apellido,
      telefono: telefono,
    );
  }
}

const _token = TokenDeVerificacion('tok');

void main() {
  late _Acceso acceso;
  late _Legal legal;
  late _Store store;
  late RegistroCubit<SesionCliente> cubit;

  setUp(() {
    acceso = _Acceso();
    legal = _Legal();
    store = _Store();
    cubit = RegistroCubit<SesionCliente>(
      acceso: acceso,
      legal: legal,
      prerregistro: store,
    );
  });
  tearDown(() => cubit.close());

  Future<void> hastaCodigo() async {
    await cubit.cargar();
    await cubit.confirmarNombre(' Ana ', 'Pérez');
    cubit.confirmarCelular('+59171234567');
    cubit.aceptar(mayorDeEdad: true, terminos: true, privacidad: true);
  }

  test(
    'flujo feliz: borra el prerregistro y entrega la sesión creada',
    () async {
      await hastaCodigo();
      expect(cubit.state.paso, PasoRegistro.codigo);
      expect(store.valor?.nombre, 'Ana');
      await cubit.codigoVerificado(_token);
      expect(cubit.state.paso, PasoRegistro.listo);
      expect(cubit.state.sesion?.nombre, 'Ana Pérez');
      expect(cubit.state.cuentaCreada, isTrue);
      expect(acceso.ultimo?.empresa, isNull);
      expect(store.valor, isNull);
      expect(acceso.ultimo?.nombre, 'Ana');
      expect(acceso.ultimo?.aceptacion.terminosVersion, '2026-3');
      expect(cubit.state.toString(), isNot(contains('Ana')));
    },
  );

  test('la empresa opcional viaja recortada y sin ella no se envía', () async {
    await cubit.cargar();
    cubit.empresa('  Agroservicios del Sur ');
    await cubit.confirmarNombre('Ana', 'Pérez');
    cubit.confirmarCelular('+59171234567');
    cubit.aceptar(mayorDeEdad: true, terminos: true, privacidad: true);
    await cubit.codigoVerificado(_token);
    expect(acceso.ultimo?.empresa, 'Agroservicios del Sur');
  });
  test('envía el otro contacto opcional según el tipo (ADR 0087)', () async {
    await hastaCodigo();
    cubit.otroContacto('ana@example.com');
    await cubit.codigoVerificado(_token);
    expect(acceso.ultimo?.correo, 'ana@example.com');
    expect(acceso.ultimo?.telefono, isNull);
  });

  test(
    'sin otro contacto no envía ninguno; uno del mismo tipo se descarta',
    () async {
      await hastaCodigo();
      cubit.otroContacto('+59170000000');
      await cubit.codigoVerificado(_token);
      expect(acceso.ultimo?.correo, isNull);
      expect(acceso.ultimo?.telefono, isNull);
    },
  );

  test('cargar retoma con el nombre guardado', () async {
    store.valor = const Prerregistro(nombre: 'Luis', apellido: 'Rojas');
    await cubit.cargar();
    expect(cubit.state.paso, PasoRegistro.celular);
    expect(cubit.state.nombre, 'Luis');
    expect(cubit.state.vigentes, isNotNull);
  });

  test('guarda el celular al confirmarlo y retoma con él cargado', () async {
    await cubit.cargar();
    await cubit.confirmarNombre('Ana', 'Pérez');
    cubit.confirmarCelular('+59171234567');
    await Future<void>.delayed(Duration.zero);
    expect(store.valor?.telefono, '+59171234567');

    // Al volver a abrir la app, «Continuar» retoma en el celular.
    final otro = RegistroCubit<SesionCliente>(
      acceso: acceso,
      legal: legal,
      prerregistro: store,
    );
    addTearDown(otro.close);
    await otro.cargar();
    expect(otro.state.paso, PasoRegistro.celular);
    expect(otro.state.nombre, 'Ana');
    expect(otro.state.telefono, '+59171234567');
  });

  test('«Editar» retoma en el nombre con lo guardado', () async {
    store.valor = const Prerregistro(
      nombre: 'Luis',
      apellido: 'Rojas',
      telefono: '+59171234567',
    );
    final editar = RegistroCubit<SesionCliente>(
      acceso: acceso,
      legal: legal,
      prerregistro: store,
      editarNombre: true,
    );
    addTearDown(editar.close);
    await editar.cargar();
    expect(editar.state.paso, PasoRegistro.nombre);
    expect(editar.state.nombre, 'Luis');
    expect(editar.state.apellido, 'Rojas');
    await editar.confirmarNombre('Luis Alberto', 'Rojas');
    expect(editar.state.paso, PasoRegistro.celular);
    expect(editar.state.telefono, '+59171234567');
    expect(store.valor?.nombre, 'Luis Alberto');
    expect(store.valor?.telefono, '+59171234567');
  });

  test('la entrada no precarga ni guarda el celular', () async {
    store.valor = const Prerregistro(
      nombre: 'Luis',
      apellido: 'Rojas',
      telefono: '+59171234567',
    );
    final entrada = RegistroCubit<SesionCliente>(
      acceso: acceso,
      legal: legal,
      prerregistro: store,
      entrar: true,
    );
    addTearDown(entrada.close);
    await entrada.cargar();
    expect(entrada.state.telefono, isEmpty);
    // El nombre guardado queda listo por si el número no tiene cuenta.
    expect(entrada.state.nombre, 'Luis');
    entrada.confirmarCelular('+59170000000');
    await Future<void>.delayed(Duration.zero);
    expect(store.valor?.telefono, '+59171234567');
  });

  test('cargar sin nombre empieza en nombre; sin red avisa', () async {
    legal.falla = const LegalExcepcion(MotivoFalloLegal.sinConexion);
    await cubit.cargar();
    expect(cubit.state.paso, PasoRegistro.nombre);
    expect(cubit.state.falla, FallaRegistro.sinConexion);
  });

  test('sin aceptar no llama al servidor', () async {
    await cubit.cargar();
    await cubit.confirmarNombre('Ana', 'Pérez');
    cubit.confirmarCelular('+59171234567');
    await cubit.codigoVerificado(_token);
    expect(acceso.llamadas, 0);
    expect(cubit.state.falla, FallaRegistro.aceptacionIncompleta);
  });

  test('ya tiene cuenta: conserva el prerregistro', () async {
    await hastaCodigo();
    acceso.falla = const RegistroCuentaYaRegistrada();
    await cubit.codigoVerificado(_token);
    expect(cubit.state.yaTieneCuenta, isTrue);
    expect(cubit.state.paso, PasoRegistro.celular);
    expect(store.valor, isNotNull);
    expect(store.borrados, 0);
  });

  test('token inválido vuelve a verificar el celular', () async {
    await hastaCodigo();
    acceso.falla = const RegistroTokenInvalido();
    await cubit.codigoVerificado(_token);
    expect(cubit.state.paso, PasoRegistro.celular);
    expect(cubit.state.falla, FallaRegistro.tokenInvalido);
    expect(store.valor, isNotNull);
  });

  test(
    'versión desactualizada: nuevas versiones, desmarca y reintenta',
    () async {
      await hastaCodigo();
      acceso.falla = const RegistroVersionLegalDesactualizada(
        LegalDemo.vigentesNuevasDemo,
      );
      await cubit.codigoVerificado(_token);
      expect(cubit.state.vigentes, LegalDemo.vigentesNuevasDemo);
      expect(cubit.state.aceptado, isFalse);
      expect(cubit.state.falla, FallaRegistro.versionLegalDesactualizada);
      expect(cubit.state.paso, PasoRegistro.codigo);
      acceso.falla = null;
      cubit.aceptar(mayorDeEdad: true, terminos: true, privacidad: true);
      await cubit.reintentar();
      expect(cubit.state.paso, PasoRegistro.listo);
      expect(acceso.ultimo?.aceptacion.terminosVersion, '2026-4');
    },
  );

  for (final c in <(RegistroConCelularFalla, FallaRegistro)>[
    (
      const RegistroDemasiadosIntentos(esperaSegundos: 30),
      FallaRegistro.demasiadosIntentos,
    ),
    (const RegistroNoDisponible(), FallaRegistro.noDisponible),
    (const RegistroSinConexion(), FallaRegistro.sinConexion),
    (const RegistroDesconocido(), FallaRegistro.desconocida),
  ]) {
    test('falla ${c.$2.name} y reintentar funciona', () async {
      await hastaCodigo();
      acceso.falla = c.$1;
      await cubit.codigoVerificado(_token);
      expect(cubit.state.falla, c.$2);
      expect(cubit.state.enviando, isFalse);
      if (c.$2 == FallaRegistro.demasiadosIntentos) {
        expect(cubit.state.esperaSegundos, 30);
      }
      expect(store.valor, isNotNull);
      acceso.falla = null;
      await cubit.reintentar();
      expect(cubit.state.paso, PasoRegistro.listo);
    });
  }

  test('doble codigoVerificado hace una sola llamada', () async {
    await hastaCodigo();
    acceso.puerta = Completer();
    final a = cubit.codigoVerificado(_token);
    final b = cubit.codigoVerificado(_token);
    acceso.puerta!.complete();
    await Future.wait([a, b]);
    expect(acceso.llamadas, 1);
  });

  test('volver y cambiarNumero conservan lo escrito', () async {
    await hastaCodigo();
    cubit.volver();
    expect(cubit.state.paso, PasoRegistro.celular);
    expect(cubit.state.telefono, '+59171234567');
    cubit.confirmarCelular('+59171234567');
    cubit.cambiarNumero();
    expect(cubit.state.paso, PasoRegistro.celular);
    cubit.volver();
    expect(cubit.state.paso, PasoRegistro.nombre);
    expect(cubit.state.nombre, 'Ana');
  });

  test('cerrar con una llamada en vuelo no emite', () async {
    await hastaCodigo();
    acceso.puerta = Completer();
    final f = cubit.codigoVerificado(_token);
    final emitidos = <RegistroEstado<SesionCliente>>[];
    final sub = cubit.stream.listen(emitidos.add);
    await cubit.close();
    acceso.puerta!.complete();
    await f;
    await sub.cancel();
    expect(emitidos.where((e) => e.paso == PasoRegistro.listo), isEmpty);
  });

  test('borrar() que lanza no pierde el estado listo', () async {
    await hastaCodigo();
    store.lanza = true;
    await cubit.codigoVerificado(_token);
    expect(cubit.state.paso, PasoRegistro.listo);
    expect(cubit.state.sesion, isNotNull);
  });

  test('leer() que lanza se trata como sin prerregistro', () async {
    store.lanza = true;
    await cubit.cargar();
    expect(cubit.state.paso, PasoRegistro.nombre);
    expect(cubit.state.vigentes, isNotNull);
  });

  test('falla de vigentes distinta de sin conexión', () async {
    legal.falla = StateError('x');
    await cubit.cargar();
    expect(cubit.state.falla, FallaRegistro.versionesNoDisponibles);
  });

  test('volver, cambiarNumero y cuenta existente descartan el token', () async {
    await hastaCodigo();
    acceso.falla = const RegistroSinConexion();
    await cubit.codigoVerificado(_token);
    expect(acceso.llamadas, 1);
    cubit.volver();
    await cubit.reintentar();
    expect(acceso.llamadas, 1);

    cubit.confirmarCelular('+59171234567');
    await cubit.codigoVerificado(_token);
    expect(acceso.llamadas, 2);
    cubit.cambiarNumero();
    await cubit.reintentar();
    expect(acceso.llamadas, 2);

    acceso.falla = const RegistroCuentaYaRegistrada();
    await cubit.codigoVerificado(_token);
    expect(acceso.llamadas, 3);
    await cubit.reintentar();
    expect(acceso.llamadas, 3);
  });

  test('reintentar simultáneo con codigoVerificado hace una llamada', () async {
    await hastaCodigo();
    acceso.falla = const RegistroSinConexion();
    await cubit.codigoVerificado(_token);
    acceso.falla = null;
    acceso.puerta = Completer();
    final a = cubit.codigoVerificado(_token);
    final b = cubit.reintentar();
    acceso.puerta!.complete();
    await Future.wait([a, b]);
    expect(acceso.llamadas, 2);
  });

  test('reintentar sin casillas tras versión nueva no llama', () async {
    await hastaCodigo();
    acceso.falla = const RegistroVersionLegalDesactualizada(
      LegalDemo.vigentesNuevasDemo,
    );
    await cubit.codigoVerificado(_token);
    await cubit.reintentar();
    expect(acceso.llamadas, 1);
    expect(cubit.state.falla, FallaRegistro.aceptacionIncompleta);
  });
}
