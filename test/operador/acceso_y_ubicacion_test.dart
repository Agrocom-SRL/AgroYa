import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
// Acceso y alta del proveedor y compresión de fotos.

import 'dart:async';
import 'dart:typed_data';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/evidencias/compresor_adaptativo.dart';
import 'package:agroya/nucleo/evidencias/compresor_evidencia.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/acceso/data/acceso_proveedor_red.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/arranque_cubit.dart';
import 'package:agroya/operador/acceso/presentation/entrada_celular_cubit.dart';
import 'package:agroya/operador/acceso/presentation/registro_cubit.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../cliente/red/dobles_red.dart';

class _AccesoFalso implements AccesoOperador {
  @override
  Future<bool> onboardingVisto() async => true;

  @override
  Future<void> marcarOnboardingVisto() async {}

  SesionProveedor? sesion;
  Object? falla;
  final llamadas = <String>[];
  int sesionesPedidas = 0;

  /// Si no es `null`, leer la sesión guardada falla así (sin red al abrir).
  Object? fallaSesion;

  @override
  Future<SesionProveedor?> sesionActual() async {
    final f = fallaSesion;
    if (f != null) throw f;
    return sesion;
  }

  @override
  Future<RegistroProveedorResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    llamadas.add('registrar');
    final f = falla;
    if (f != null) {
      falla = null;
      throw f;
    }
    return RegistroProveedorResultado(
      sesion: sesion = const SesionProveedor(
        nombre: 'Carlos Mamani',
        usuario: '',
        rol: 'proveedor',
      ),
      siguiente: null,
    );
  }

  /// Lo que responde la próxima entrada con el celular; sin nada, abre la
  /// sesión.
  EntradaConCelularResultado<SesionProveedor>? entrada;
  final tokensDeEntrada = <String>[];

  @override
  Future<EntradaConCelularResultado<SesionProveedor>> entrarConCelular(
    TokenDeVerificacion token,
  ) async {
    tokensDeEntrada.add(token.valor);
    final r = entrada;
    if (r != null) {
      entrada = null;
      return r;
    }
    return EntradaConCelularAbierta(
      sesion: sesion = const SesionProveedor(
        nombre: 'Carlos Mamani',
        usuario: 'carlos',
        rol: 'proveedor',
      ),
      falta: const [],
    );
  }

  @override
  Future<void> cerrarSesion() async => sesion = null;
}

class _DronesFalso implements RegistroDronesRepositorio {
  final llamadas = <String>[];
  Object? fallaAlSubir;

  @override
  Future<int> registrarDron(DatosDron datos) async {
    llamadas.add('dron');
    return 4;
  }

  @override
  Future<void> subirFoto(int dronId, FotoDronLista foto) async {
    final f = fallaAlSubir;
    if (f != null) {
      fallaAlSubir = null;
      throw f;
    }
    llamadas.add('foto:${foto.bytes.first}');
  }
}

class _SelectorFalso implements SelectorImagen {
  @override
  Future<Uint8List?> tomarFoto() async => Uint8List.fromList([1, 2, 3]);

  @override
  Future<Uint8List?> elegirDeGaleria() async => Uint8List.fromList([4, 5, 6]);

  @override
  Future<Uint8List?> tomarSelfie() async => null;
}

class _CompresorIdentidad implements CompresorEvidencia {
  @override
  Future<Uint8List> comprimir(Uint8List bytes) async => bytes;
}

const _persona = DatosRegistroConCelular(
  token: TokenDeVerificacion('tok-wa'),
  nombre: 'Carlos',
  apellido: 'Mamani',
  aceptacion: AceptacionLegal(
    terminosVersion: '2026-3',
    privacidadVersion: '2026-3',
  ),
);

final _dron = DatosDron(
  marca: 'DJI',
  modelo: 'Agras T40',
  capacidadTanqueL: Decimal.parse('40'),
);

void main() {
  group('acceso real', () {
    late EntornoRed e;

    setUp(() => e = EntornoRed(token: null));

    test('cerrar sesión borra el token aunque no haya red', () async {
      e.tokens.token = 'abc';
      e.servidor.sinRed = true;
      final a = AccesoRedOperador(
        api: e.api,
        tokenStore: e.tokens,
        dispositivoStore: DispositivoFijo(),
        rolesPreferidos: const ['operador'],
        nombreDispositivo: 'x',
      );
      await a.cerrarSesion();
      expect(e.tokens.token, isNull);
    });

    test('el dron va sin serie, año ni ancho, y la foto solo con el '
        'archivo', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones',
        codigo: 201,
        cuerpo: {
          'dron': {'id': 4},
        },
      );
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones/4/fotos',
        codigo: 201,
        cuerpo: {'foto': {}},
      );
      final repo = RegistroDronesRed(MarketplaceHttp(e.api));
      final id = await repo.registrarDron(_dron);
      expect(id, 4);
      final cuerpo =
          e.servidor.de('POST', '/api/proveedores/drones').single.cuerpo!
              as Map;
      expect(cuerpo['capacidad_tanque_l'], '40');
      expect(
        cuerpo.keys,
        unorderedEquals(['marca', 'modelo', 'capacidad_tanque_l']),
      );
      await repo.subirFoto(4, FotoDronLista(Uint8List.fromList([1])));
      final foto = e.servidor
          .de('POST', '/api/proveedores/drones/4/fotos')
          .single;
      final form = foto.cuerpo! as FormData;
      expect(form.fields, isEmpty);
      expect(form.files.single.key, 'archivo');
    });
  });

  group('puerta de acceso', () {
    ArranqueCubit<SesionProveedor> arranque(
      _AccesoFalso acceso, {
      Stream<void>? sesionExpirada,
    }) =>
        ArranqueCubit<SesionProveedor>(acceso, sesionExpirada: sesionExpirada);

    EntradaCelularCubit entrada(
      _AccesoFalso acceso,
      ArranqueCubit<SesionProveedor> c,
    ) => EntradaCelularCubit(
      acceso,
      AppLocalizationsEs(),
      alEntrar: c.sesionIniciada,
    );

    test('sin sesión guardada muestra el ingreso', () async {
      final cubit = arranque(_AccesoFalso());
      await cubit.resolver();
      expect(cubit.state.etapa, EtapaArranque.acceso);
      await cubit.close();
    });

    test('con sesión guardada entra directo', () async {
      final acceso = _AccesoFalso()
        ..sesion = const SesionProveedor(
          nombre: 'Rodrigo',
          usuario: 'rodrigo',
          rol: 'operador',
        );
      final cubit = arranque(acceso);
      await cubit.resolver();
      expect(cubit.state.etapa, EtapaArranque.dentro);
      await cubit.close();
    });

    test('entrar con el celular abre la sesión con el token', () async {
      final acceso = _AccesoFalso();
      final cubit = arranque(acceso);
      final e = entrada(acceso, cubit);
      final sinCuenta = await e.entrarConCelular('tok-1');
      expect(sinCuenta, isFalse);
      expect(acceso.tokensDeEntrada, ['tok-1']);
      expect(cubit.state.etapa, EtapaArranque.dentro);
      await e.close();
      await cubit.close();
    });

    test('un número sin cuenta sigue al registro sin abrir sesión', () async {
      final acceso = _AccesoFalso()
        ..entrada = const EntradaConCelularSinCuenta();
      final cubit = arranque(acceso);
      final e = entrada(acceso, cubit);
      final sinCuenta = await e.entrarConCelular('tok-1');
      expect(sinCuenta, isTrue);
      expect(e.state.mensaje, isNull);
      expect(e.state.enviando, isFalse);
      expect(cubit.state.etapa, isNot(EtapaArranque.dentro));
      await e.close();
      await cubit.close();
    });

    test('entrar con error deja el mensaje y se puede reintentar', () async {
      final acceso = _AccesoFalso()
        ..entrada = const EntradaConCelularFallida(
          MotivoFallaEntradaConCelular.tokenInvalido,
        );
      final cubit = arranque(acceso);
      final e = entrada(acceso, cubit);
      await e.entrarConCelular('tok-1');
      expect(
        e.state.mensaje,
        AppLocalizationsEs().proveedorEntradaVerificacionVencida,
      );
      await e.entrarConCelular('tok-2');
      expect(cubit.state.etapa, EtapaArranque.dentro);
      await e.close();
      await cubit.close();
    });

    test('sin señal la entrada lo avisa como falta de conexión', () async {
      final acceso = _AccesoFalso()
        ..entrada = const EntradaConCelularFallida(
          MotivoFallaEntradaConCelular.sinConexion,
        );
      final cubit = arranque(acceso);
      final e = entrada(acceso, cubit);
      await e.entrarConCelular('tok-1');
      expect(e.state.sinConexion, isTrue);
      await e.close();
      await cubit.close();
    });

    test('un 401 en pleno uso vuelve al ingreso con el aviso', () async {
      final vencida = StreamController<void>();
      final acceso = _AccesoFalso()
        ..sesion = const SesionProveedor(
          nombre: 'R',
          usuario: 'r',
          rol: 'operador',
        );
      final cubit = arranque(acceso, sesionExpirada: vencida.stream);
      await cubit.resolver();
      vencida.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.etapa, EtapaArranque.acceso);
      expect(cubit.state.sesionVencida, isTrue);
      // La entrada lo explica.
      final e = EntradaCelularCubit(
        acceso,
        AppLocalizationsEs(),
        alEntrar: cubit.sesionIniciada,
        sesionVencida: cubit.state.sesionVencida,
      );
      expect(
        e.state.mensaje,
        AppLocalizationsEs().proveedorAccesoSesionVencioEntraNuevo,
      );
      await e.close();
      await vencida.close();
      await cubit.close();
    });

    test('salir cierra la sesión', () async {
      final acceso = _AccesoFalso();
      final cubit = arranque(acceso);
      final e = entrada(acceso, cubit);
      await e.entrarConCelular('tok-1');
      await cubit.cerrarSesion();
      expect(acceso.sesion, isNull);
      expect(cubit.state.etapa, EtapaArranque.acceso);
      await e.close();
      await cubit.close();
    });
  });

  group('alta del proveedor', () {
    RegistroCubit crear(_AccesoFalso a, _DronesFalso d) => RegistroCubit(
      acceso: a,
      drones: d,
      selector: _SelectorFalso(),
      compresor: _CompresorIdentidad(),
      l10n: AppLocalizationsEs(),
    );

    Future<void> conTresFotos(RegistroCubit c) async {
      await c.elegirFoto(deGaleria: false);
      await c.elegirFoto(deGaleria: true);
      await c.elegirFoto(deGaleria: false);
    }

    test('las fotos son libres: basta una, sin tipo', () async {
      final c = crear(_AccesoFalso(), _DronesFalso());
      expect(c.state.fotosListas, isFalse);
      await c.elegirFoto(deGaleria: true);
      expect(c.state.fotosListas, isTrue);
      expect(c.state.fotos, hasLength(1));
      await conTresFotos(c);
      expect(c.state.fotos, hasLength(4));
      for (final clave in [...c.state.fotos.keys]) {
        c.quitarFoto(clave);
      }
      expect(c.state.fotosListas, isFalse);
      await c.close();
    });

    test('solo con los datos personales: crea la cuenta y llega al paso '
        'opcional del dron', () async {
      final a = _AccesoFalso();
      final d = _DronesFalso();
      final c = crear(a, d);
      await c.crearCuenta(_persona);
      expect(a.llamadas, ['registrar']);
      expect(d.llamadas, isEmpty);
      expect(c.state.paso, PasoRegistro.dron);
      expect(c.state.terminado, isFalse);
      await c.close();
    });

    test('«Agregar después» termina sin llamar al alta de dron', () async {
      final a = _AccesoFalso();
      final d = _DronesFalso();
      final c = crear(a, d);
      await c.crearCuenta(_persona);
      c.omitir();
      expect(c.state.terminado, isTrue);
      expect(d.llamadas, isEmpty);
      await c.close();
    });

    test('dron y fotos opcionales, en ese orden', () async {
      final a = _AccesoFalso();
      final d = _DronesFalso();
      final c = crear(a, d);
      await conTresFotos(c);
      await c.crearCuenta(_persona);
      await c.guardarDron(_dron);
      expect(c.state.paso, PasoRegistro.fotos);
      await c.guardarFotos();
      expect(d.llamadas, ['dron', 'foto:1', 'foto:4', 'foto:1']);
      expect(c.state.terminado, isTrue);
      await c.close();
    });

    test(
      'si falla una foto, reintentar no repite la cuenta ni el dron',
      () async {
        final a = _AccesoFalso();
        final d = _DronesFalso()..fallaAlSubir = const SinConexion();
        final c = crear(a, d);
        await conTresFotos(c);
        await c.crearCuenta(_persona);
        await c.guardarDron(_dron);
        await c.guardarFotos();
        expect(c.state.terminado, isFalse);
        expect(c.state.mensaje, contains('Sin conexión'));
        expect(c.state.paso, PasoRegistro.fotos);
        await c.guardarFotos();
        expect(a.llamadas, ['registrar']);
        expect(d.llamadas.where((x) => x == 'dron'), hasLength(1));
        expect(d.llamadas.where((x) => x.startsWith('foto')), hasLength(3));
        expect(c.state.terminado, isTrue);
        await c.close();
      },
    );
  });

  group('compresión de fotos', () {
    test('se detiene en la primera pasada que baja de 300 KB', () async {
      final pasadas = <(int, int)>[];
      final c = CompresorEvidenciaAdaptativo(
        pasada: (bytes, lado, calidad) async {
          pasadas.add((lado, calidad));
          return Uint8List(pasadas.length >= 2 ? 200 * 1024 : 400 * 1024);
        },
      );
      final r = await c.comprimir(Uint8List(5 * 1024 * 1024));
      expect(r.lengthInBytes, lessThan(topeBytesEvidencia));
      expect(pasadas, [(1280, 70), (1280, 55)]);
    });

    test(
      'si ninguna pasada alcanza, no sube una foto que el servidor rechaza',
      () async {
        final c = CompresorEvidenciaAdaptativo(
          pasada: (bytes, lado, calidad) async => Uint8List(400 * 1024),
        );
        await expectLater(
          c.comprimir(Uint8List(10)),
          throwsA(isA<FotoDemasiadoPesada>()),
        );
      },
    );
  });

  test('sin red al abrir con sesión guardada: «Sin señal», no el ingreso '
      '(ADR 0049)', () async {
    final acceso = _AccesoFalso()
      ..fallaSesion = const ApiExcepcionRed()
      ..sesion = const SesionProveedor(
        nombre: 'Carlos Mamani',
        usuario: '',
        rol: 'proveedor',
      );
    final cubit = ArranqueCubit<SesionProveedor>(acceso);
    addTearDown(cubit.close);
    await cubit.resolver();
    expect(cubit.state.etapa, EtapaArranque.sinSenal);

    acceso.fallaSesion = null;
    await cubit.reintentar();
    expect(cubit.state.etapa, EtapaArranque.dentro);
  });
}
