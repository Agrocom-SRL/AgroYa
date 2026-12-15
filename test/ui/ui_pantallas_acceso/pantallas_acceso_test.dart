import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
// Pantallas 01 a 05 del plan 02 (portadas, datos personales y
// equipo): comportamiento y goldens en claro y oscuro (cliente) y en modo
// campo (operador), a ancho de teléfono chico y grande, con la fuente real.
//
// Regenerar: flutter test --update-goldens test/ui/ui_pantallas_acceso
// Los goldens solo se comparan en macOS; en otra plataforma la prueba monta
// cada pantalla y falla ante un desborde.

import 'dart:io' show Platform;

import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart'
    hide
        MotivoFalloAcceso,
        RegistroConCelularResultado,
        DatosRegistroConCelular;
import 'package:agroya/cliente/acceso/presentation/login_cliente_pantalla.dart';
import 'package:agroya/cliente/acceso/presentation/onboarding_cubit.dart';
import 'package:agroya/cliente/acceso/presentation/onboarding_pantalla.dart';
import 'package:agroya/cliente/acceso/presentation/registro_cliente_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/cuenta_ya_registrada_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/acceso_cubit.dart';
import 'package:agroya/operador/acceso/presentation/acceso_pantallas.dart';
import 'package:agroya/operador/acceso/presentation/portada_operador_pantalla.dart';
import 'package:agroya/operador/acceso/presentation/registro_cubit.dart';
import 'package:agroya/operador/acceso/presentation/registro_proveedor_pantalla.dart';
import 'package:agroya/nucleo/auth/presentation/pagina_acceso.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/ui/componentes/armazon_ondas_campo.dart';
import 'package:agroya/nucleo/ui/componentes/barra_acciones_campo.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/l10n/app_localizations.dart';

import '../../cliente/dobles_cliente.dart';
import '../../nucleo/auth/cuenta/ayudas_verificacion.dart';

const _chico = Size(360, 640);
const _grande = Size(412, 915);

final bool _conGoldens = Platform.isMacOS;

const _fotos = [
  ImagenesCampo.dronAgrasT50,
  ImagenesCampo.dronPulverizando,
  ImagenesCampo.dronPulverizandoVertical,
  ImagenesCampo.equipoDron,
  ImagenesCampo.portadaOperador,
  ImagenesCampo.portadaOperadorAncha,
  ImagenesCampo.simbolo,
  ImagenesCampo.simboloOscuro,
];

class _AccesoFalso implements AccesoProveedorRepositorio {
  @override
  Future<SesionProveedor?> sesionActual() async => null;

  @override
  Future<SesionProveedor> iniciarSesion({
    required String usuario,
    required String contrasena,
  }) async => throw const AccesoProveedorExcepcion(
    MotivoFalloAcceso.credencialesInvalidas,
  );

  @override
  Future<void> registrar(DatosPersona datos) async {}

  @override
  Future<RegistroConCelularResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) => throw UnimplementedError();

  @override
  Future<EntradaConCelularResultado<SesionProveedor>> entrarConCelular(
    TokenDeVerificacion token,
  ) => throw UnimplementedError();

  @override
  Future<void> cerrarSesion() async {}
}

class _DronesFalso implements RegistroDronesRepositorio {
  @override
  Future<int> registrarDron(DatosDron datos) async => 1;

  @override
  Future<void> subirFoto(int dronId, FotoDronLista foto) async {}
}

class _Imagenes implements SelectorImagen {
  @override
  Future<Uint8List?> tomarFoto() async => null;

  @override
  Future<Uint8List?> tomarSelfie() async => null;

  @override
  Future<Uint8List?> elegirDeGaleria() async => null;
}

Future<void> _montar(
  WidgetTester tester,
  Widget pantalla, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Size tamano = _grande,
  double escala = 1,
  bool reducir = true,
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: modo),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(escala),
          disableAnimations: reducir,
        ),
        child: child!,
      ),
      home: pantalla,
    ),
  );
  await tester.runAsync(() async {
    final contexto = tester.element(find.byType(MaterialApp));
    for (final f in _fotos) {
      await precacheImage(AssetImage(f), contexto);
      // El fondo del acceso decodifica al ancho de la pantalla.
      await precacheImage(
        ResizeImage.resizeIfNeeded(
          (tamano.width * 2).round(),
          null,
          AssetImage(f),
        ),
        contexto,
      );
    }
  });
  await tester.pump(const Duration(milliseconds: 50));
}

Widget _portadas({VoidCallback? alTerminar, VoidCallback? alComenzar}) =>
    RepositoryProvider<AccesoRepositorio>.value(
      value: AccesoDemo(almacenFijo(), latencia: Duration.zero),
      child: OnboardingPantalla(
        alTerminar: alTerminar ?? () {},
        alComenzar: alComenzar,
      ),
    );

Future<void> _golden(WidgetTester tester, String nombre) async {
  if (!_conGoldens) return;
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$nombre.png'),
  );
}

/// Monta un registro y pasa su primer paso, «Verifica tu número» (ADR 0071),
/// con el repositorio demo, para llegar a los datos.
Future<void> _montarRegistro(
  WidgetTester tester,
  Widget pantalla, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Size tamano = _grande,
  double escala = 1,
}) async {
  await _montar(tester, pantalla, modo: modo, tamano: tamano, escala: escala);
  await verificarCelularEnRegistro(tester);
}

String _tam(Size t) => '${t.width.toInt()}x${t.height.toInt()}';

/// La puerta de acceso del operador, sin sesión: la portada o el ingreso.
Widget _puertaOperador({bool conPortada = false}) => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<AccesoProveedorRepositorio>.value(value: _AccesoFalso()),
    RepositoryProvider<RegistroDronesRepositorio>.value(value: _DronesFalso()),
    RepositoryProvider<SelectorImagen>.value(value: _Imagenes()),
  ],
  child: BlocProvider(
    create: (_) => AccesoCubit(_AccesoFalso(), AppLocalizationsEs())..iniciar(),
    child: PuertaAcceso(
      conPortada: conPortada,
      construir: (_, _) => const SizedBox(),
    ),
  ),
);

Widget _registro() => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<LegalRepositorio>.value(value: LegalDemo()),
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: CuentaSeguridadDemo(),
    ),
  ],
  child: BlocProvider(
    create: (_) => RegistroCubit(
      acceso: _AccesoFalso(),
      drones: _DronesFalso(),
      selector: _Imagenes(),
      l10n: AppLocalizationsEs(),
    ),
    child: RegistroProveedorPantalla(alTerminar: () {}),
  ),
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    Future<void> fuente(String familia, String ruta) async {
      final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
      await cargador.load();
    }

    await fuente('Manrope', 'assets/fonts/Manrope.ttf');
    await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  group('01 portadas · comportamiento', () {
    testWidgets('avanza sola cada 3,5 s y da la vuelta', (tester) async {
      await _montar(tester, _portadas(), reducir: false);
      final cubit = tester
          .element(find.byType(PageView))
          .read<OnboardingCubit>();
      expect(cubit.state.paso, 0);
      await tester.pump(const Duration(milliseconds: 3400));
      expect(cubit.state.paso, 0);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.paso, 1);
      await tester.pump(const Duration(milliseconds: 3500));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 3500));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.paso, 0, reason: 'después de la tercera vuelve');
    });

    testWidgets('se pausa mientras se toca y reinicia la cuenta al soltar', (
      tester,
    ) async {
      await _montar(tester, _portadas(), reducir: false);
      final cubit = tester
          .element(find.byType(PageView))
          .read<OnboardingCubit>();
      final gesto = await tester.startGesture(
        tester.getCenter(find.byType(PageView)),
      );
      await tester.pump(const Duration(seconds: 8));
      expect(cubit.state.paso, 0, reason: 'pausado con el dedo puesto');
      await gesto.up();
      await tester.pump(const Duration(milliseconds: 3000));
      expect(cubit.state.paso, 0, reason: 'la cuenta empezó de nuevo');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.paso, 1);
    });

    testWidgets('tocar un punto salta a esa portada', (tester) async {
      await _montar(tester, _portadas(), reducir: false);
      final cubit = tester
          .element(find.byType(PageView))
          .read<OnboardingCubit>();
      await tester.tap(find.byKey(const Key('onboarding-punto-2')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.paso, 2);
      expect(find.text('Pagas lo que se fumigó'), findsOneWidget);
    });

    testWidgets('con reducir movimiento no avanza sola', (tester) async {
      await _montar(tester, _portadas());
      final cubit = tester
          .element(find.byType(PageView))
          .read<OnboardingCubit>();
      await tester.pump(const Duration(seconds: 20));
      expect(cubit.state.paso, 0);
      await tester.tap(find.byKey(const Key('onboarding-punto-1')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(cubit.state.paso, 1);
    });

    testWidgets('Comenzar abre el registro', (tester) async {
      var comenzar = 0;
      var terminar = 0;
      await _montar(
        tester,
        _portadas(alComenzar: () => comenzar++, alTerminar: () => terminar++),
      );
      await tester.tap(find.byKey(const Key('onboarding-continuar')));
      await tester.pump(const Duration(milliseconds: 50));
      expect((comenzar, terminar), (1, 0));
    });

    testWidgets('Ya tengo cuenta abre el ingreso', (tester) async {
      var comenzar = 0;
      var terminar = 0;
      await _montar(
        tester,
        _portadas(alComenzar: () => comenzar++, alTerminar: () => terminar++),
      );
      await tester.tap(find.byKey(const Key('onboarding-tengo-cuenta')));
      await tester.pump(const Duration(milliseconds: 50));
      expect((comenzar, terminar), (0, 1));
    });

    testWidgets('Saltar termina la presentación', (tester) async {
      var terminar = 0;
      await _montar(tester, _portadas(alTerminar: () => terminar++));
      await tester.tap(find.byKey(const Key('onboarding-saltar')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(terminar, 1);
    });

    testWidgets('se lee completo con el texto al 200 %', (tester) async {
      await _montar(tester, _portadas(), tamano: _chico, escala: 2);
      expect(tester.takeException(), isNull);
      expect(find.text('Comenzar'), findsOneWidget);
    });
  });

  group('04 registro del cliente · asistente por pasos', () {
    Widget registro() => MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AccesoRepositorio>.value(
          value: AccesoDemo(almacenFijo(), latencia: Duration.zero),
        ),
        RepositoryProvider<LegalRepositorio>.value(value: LegalDemo()),
        RepositoryProvider<CuentaSeguridadRepositorio>.value(
          value: CuentaSeguridadDemo(),
        ),
      ],
      child: RegistroClientePantalla(alEntrar: (_) {}, alVolver: () {}),
    );

    Future<void> llenarYContinuar(WidgetTester tester) async {
      for (final par in {
        'registro-nombre': 'Ana Roca',
        'registro-usuario': 'ana.finca',
        'registro-contrasena': 'segura123',
        'registro-correo': 'ana.roca@correo.bo',
      }.entries) {
        await tester.enterText(find.byKey(Key(par.key)), par.value);
      }
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(find.byKey(const Key('registro-continuar')));
      await tester.tap(find.byKey(const Key('registro-continuar')));
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets(
      '«Asociar a una empresa» (paso 2) pide razón social, NIT y cargo; sin '
      'él no',
      (tester) async {
        await _montarRegistro(tester, registro());
        // El paso 1 no trae los datos de empresa.
        expect(find.byKey(const Key('registro-empresa')), findsNothing);
        await llenarYContinuar(tester);
        expect(find.byKey(const Key('registro-razon-social')), findsNothing);
        // No hay selector excluyente ni aviso de «contáctanos».
        expect(find.byKey(const Key('registro-tipo')), findsNothing);
        await tester.ensureVisible(find.byKey(const Key('registro-empresa')));
        await tester.tap(find.byKey(const Key('registro-empresa')));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byKey(const Key('registro-razon-social')), findsOneWidget);
        expect(
          find.byKey(const Key('registro-documento-fiscal')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('registro-cargo')), findsOneWidget);
        await tester.tap(find.byKey(const Key('registro-empresa')));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byKey(const Key('registro-razon-social')), findsNothing);
      },
    );

    for (final tamano in [_chico, _grande]) {
      final t = _tam(tamano);
      testWidgets('golden paso 2 «Empresa», claro $t', (tester) async {
        await _montarRegistro(tester, registro(), tamano: tamano);
        await llenarYContinuar(tester);
        await tester.tap(find.byKey(const Key('registro-empresa')));
        await tester.pumpAndSettle();
        await _golden(tester, 'registro_cliente_paso2_claro_$t');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('el paso 1 se lee con el texto al 200 % a 360', (tester) async {
      await _montarRegistro(tester, registro(), tamano: _chico, escala: 2);
      expect(tester.takeException(), isNull);
    });
  });

  group('goldens', () {
    for (final tamano in [_chico, _grande]) {
      final t = _tam(tamano);

      testWidgets('portadas, claro $t', (tester) async {
        await _montar(tester, _portadas(), tamano: tamano);
        await _golden(tester, 'portada_1_claro_$t');
        await tester.tap(find.byKey(const Key('onboarding-punto-1')));
        await tester.pump(const Duration(milliseconds: 50));
        await _golden(tester, 'portada_2_claro_$t');
        await tester.tap(find.byKey(const Key('onboarding-punto-2')));
        await tester.pump(const Duration(milliseconds: 50));
        await _golden(tester, 'portada_3_claro_$t');
        expect(tester.takeException(), isNull);
      });

      testWidgets('registro del operador: datos y equipo, campo $t', (
        tester,
      ) async {
        await _montarRegistro(
          tester,
          _registro(),
          modo: ModoVisualCampo.oscuro,
          tamano: tamano,
        );
        expect(find.text('1 de 3'), findsOneWidget);
        await _golden(tester, 'registro_datos_campo_$t');
        expect(tester.takeException(), isNull);
      });

      testWidgets('registro del operador: datos, claro $t', (tester) async {
        await _montarRegistro(tester, _registro(), tamano: tamano);
        await _golden(tester, 'registro_datos_claro_$t');
        expect(tester.takeException(), isNull);
      });
    }

    for (final (modo, nombre) in [
      (ModoVisualCampo.oscuro, 'campo'),
      (ModoVisualCampo.claro, 'claro'),
    ]) {
      testWidgets('registro del operador: equipo (paso 2), $nombre', (
        tester,
      ) async {
        final cubit = _RegistroEnPaso(PasoRegistro.dron);
        await _montar(
          tester,
          RepositoryProvider<LegalRepositorio>.value(
            value: LegalDemo(),
            child: BlocProvider<RegistroCubit>.value(
              value: cubit,
              child: RegistroProveedorPantalla(alTerminar: () {}),
            ),
          ),
          modo: modo,
        );
        expect(find.text('2 de 3'), findsOneWidget);
        expect(find.text('Guardar dron'), findsOneWidget);
        expect(find.text('Agregar después'), findsOneWidget);
        expect(find.text('Tu equipo'), findsOneWidget);
        await _golden(tester, 'registro_equipo_${nombre}_412x915');
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('acceso del operador · goldens', () {
    for (final (tamano, escala) in [
      (_chico, 1.0),
      (_chico, 2.0),
      (_grande, 1.0),
      (_grande, 2.0),
    ]) {
      final t = '${_tam(tamano)}_x${escala.toInt()}';
      for (final (modo, nombre) in [
        (ModoVisualCampo.claro, 'claro'),
        (ModoVisualCampo.oscuro, 'oscuro'),
      ]) {
        testWidgets('portada del operador, $nombre $t', (tester) async {
          await _montar(
            tester,
            _puertaOperador(conPortada: true),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.byType(PortadaOperadorPantalla), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _golden(tester, 'portada_operador_${nombre}_$t');
        });

        testWidgets('ingreso del operador, $nombre $t', (tester) async {
          await _montar(
            tester,
            _puertaOperador(),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.text('Ingresa a tu cuenta'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _golden(tester, 'ingreso_operador_${nombre}_$t');
        });

        testWidgets('registro del operador, paso 1, $nombre $t', (
          tester,
        ) async {
          await _montarRegistro(
            tester,
            _registro(),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          expect(find.textContaining('1 de 3'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _golden(tester, 'registro_operador_${nombre}_$t');
        });
      }
    }

    testWidgets('registro del operador en revisión, claro y oscuro', (
      tester,
    ) async {
      for (final (modo, nombre) in [
        (ModoVisualCampo.claro, 'claro'),
        (ModoVisualCampo.oscuro, 'oscuro'),
      ]) {
        final cubit = _RegistroTerminado();
        await _montar(
          tester,
          RepositoryProvider<LegalRepositorio>.value(
            value: LegalDemo(),
            child: BlocProvider<RegistroCubit>.value(
              value: cubit,
              child: RegistroProveedorPantalla(alTerminar: () {}),
            ),
          ),
          modo: modo,
          tamano: _chico,
        );
        expect(find.text('Tu registro está en revisión'), findsOneWidget);
        expect(find.text('Ingresar a la app'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _golden(tester, 'registro_operador_revision_${nombre}_360x640');
      }
    });
  });

  _accesoConFotoDeFondo();
}

Widget _loginCliente() => RepositoryProvider<AccesoRepositorio>.value(
  value: AccesoDemo(almacenFijo(), latencia: Duration.zero),
  child: LoginClientePantalla(alEntrar: (_) {}, alCrearCuenta: () {}),
);

Widget _registroCliente() => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<AccesoRepositorio>.value(
      value: AccesoDemo(almacenFijo(), latencia: Duration.zero),
    ),
    RepositoryProvider<LegalRepositorio>.value(value: LegalDemo()),
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: CuentaSeguridadDemo(),
    ),
  ],
  child: RegistroClientePantalla(alEntrar: (_) {}, alVolver: () {}),
);

Widget _recuperar(AppCuenta app) =>
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: CuentaSeguridadDemo(),
      child: RecuperarAccesoPantalla(app: app),
    );

Widget _recuperarCon(AppCuenta app, CuentaSeguridadDemo repo) =>
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: repo,
      child: RecuperarAccesoPantalla(app: app),
    );

Widget _yaRegistrada(AppCuenta app) => CuentaYaRegistradaPantalla(
  app: app,
  alIniciarSesion: () {},
  alRecuperarAcceso: () {},
);

/// Claves de los widgets de estructura, en el orden en que aparecen.
List<String> _estructura(WidgetTester tester) {
  final tipos = <String, Finder>{
    'pagina': find.byType(PaginaAcceso),
    'marca': find.byType(EncabezadoDeMarca),
    'campo': find.byType(CampoFormularioMarketplace),
    'accion': find.byType(BarraAccionesCampo),
  };
  return [
    for (final e in tipos.entries)
      for (var i = 0; i < e.value.evaluate().length; i++) e.key,
  ];
}

void _accesoConFotoDeFondo() {
  group('acceso como página completa', () {
    final pantallas = <String, (Widget Function(), RolApp)>{
      'ingreso del cliente': (_loginCliente, RolApp.cliente),
      'registro del cliente': (_registroCliente, RolApp.cliente),
      'ingreso del operador': (_puertaOperador, RolApp.operador),
      'registro del operador': (_registro, RolApp.operador),
      'recuperar acceso del cliente': (
        () => _recuperar(AppCuenta.cliente),
        RolApp.cliente,
      ),
      'recuperar acceso del operador': (
        () => _recuperar(AppCuenta.proveedor),
        RolApp.operador,
      ),
      'cuenta ya registrada del cliente': (
        () => _yaRegistrada(AppCuenta.cliente),
        RolApp.cliente,
      ),
      'cuenta ya registrada del operador': (
        () => _yaRegistrada(AppCuenta.proveedor),
        RolApp.operador,
      ),
    };

    for (final MapEntry(key: nombre, value: (construir, rol))
        in pantallas.entries) {
      for (final modo in ModoVisualCampo.values) {
        testWidgets('$nombre es una página con la marca de su rol, '
            '${modo.name}', (tester) async {
          await _montar(tester, construir(), modo: modo, tamano: _chico);
          expect(
            find.byType(PaginaAcceso).evaluate().length +
                find.byType(ArmazonOndasCampo).evaluate().length,
            1,
          );
          final marca = tester.widget<EncabezadoDeMarca>(
            find.byType(EncabezadoDeMarca),
          );
          expect(marca.rol, rol);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('el ingreso es simétrico en las dos apps', (tester) async {
      await _montar(tester, _loginCliente(), tamano: _chico);
      final cliente = _estructura(tester);
      await _montar(tester, _puertaOperador(), tamano: _chico);
      expect(_estructura(tester), cliente);
    });

    testWidgets('el ingreso usa los mismos tamaños de fuente en las dos apps', (
      tester,
    ) async {
      Future<List<double?>> medidas(Widget pantalla) async {
        await _montar(tester, pantalla, tamano: _chico);
        double? tam(Finder f) => tester.widget<Text>(f.first).style?.fontSize;
        final campos = find.byType(CampoFormularioMarketplace);
        return [
          tam(find.text('Ingresa a tu cuenta')),
          tam(
            find.descendant(
              of: campos.first,
              matching: find.text(
                tester
                    .widget<CampoFormularioMarketplace>(campos.first)
                    .etiqueta,
              ),
            ),
          ),
          tester
              .widget<EditableText>(
                find.descendant(
                  of: campos.first,
                  matching: find.byType(EditableText),
                ),
              )
              .style
              .fontSize,
          DefaultTextStyle.of(
            tester.element(find.text('Regístrate')),
          ).style.fontSize,
        ];
      }

      final cliente = await medidas(_loginCliente());
      final operador = await medidas(_puertaOperador());
      expect(operador, cliente);
      expect(cliente.whereType<double>().length, 4);
    });

    testWidgets('el armazón de ondas: el formulario es alcanzable con el '
        'teclado abierto y con el texto al 200 %', (tester) async {
      for (final pantalla in [_loginCliente, _puertaOperador]) {
        await _montar(tester, pantalla(), tamano: _chico, escala: 2);
        expect(tester.takeException(), isNull);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
        addTearDown(tester.view.resetViewInsets);
        await tester.pump();
        expect(tester.takeException(), isNull);
        final contrasena = find.byType(CampoFormularioMarketplace).last;
        await tester.ensureVisible(contrasena);
        await tester.pump();
        expect(
          tester.getRect(contrasena).bottom,
          lessThanOrEqualTo(_chico.height - 300 + 1),
        );
        tester.view.resetViewInsets();
      }
    });

    testWidgets('el ingreso no ofrece redes sociales', (tester) async {
      await _montar(tester, _loginCliente(), tamano: _chico);
      for (final red in ['Google', 'Facebook', 'Apple']) {
        expect(find.textContaining(red), findsNothing);
      }
    });

    testWidgets('la recuperación es simétrica en las dos apps', (tester) async {
      await _montar(tester, _recuperar(AppCuenta.cliente), tamano: _chico);
      final cliente = _estructura(tester);
      await _montar(tester, _recuperar(AppCuenta.proveedor), tamano: _chico);
      expect(_estructura(tester), cliente);
    });

    testWidgets('la marca de recuperación y de «Ya tienes una cuenta» queda al '
        'mismo margen que en el ingreso, con la flecha en su propia fila', (
      tester,
    ) async {
      await _montar(tester, _recuperar(AppCuenta.cliente), tamano: _chico);
      final margen = tester.getTopLeft(find.byType(EncabezadoDeMarca)).dx;
      for (final pantalla in [
        _recuperar(AppCuenta.cliente),
        _recuperar(AppCuenta.proveedor),
        _yaRegistrada(AppCuenta.cliente),
        _yaRegistrada(AppCuenta.proveedor),
      ]) {
        await _montar(tester, pantalla, tamano: _chico);
        final marca = tester.getRect(find.byType(EncabezadoDeMarca));
        final flecha = tester.getRect(find.byKey(const Key('acceso-volver')));
        expect(marca.left, margen);
        expect(flecha.bottom, lessThanOrEqualTo(marca.top));
        expect(flecha.width, greaterThanOrEqualTo(48));
      }
    });

    testWidgets('el paso 1 del registro del cliente no trae flecha de volver '
        'y se cierra con la ✕', (tester) async {
      await _montarRegistro(tester, _registroCliente(), tamano: _chico);
      expect(find.byKey(const Key('registro-cliente-cerrar')), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    });

    testWidgets('con el texto al 200 % el registro del operador compacta la '
        'marca y deja más alto al contenido', (tester) async {
      await _montarRegistro(tester, _registro(), tamano: _chico);
      final normal = tester.getSize(find.byType(EncabezadoDeMarca)).height;
      expect(find.text('AgroYa'), findsOneWidget);
      await _montarRegistro(tester, _registro(), tamano: _chico, escala: 2);
      expect(find.text('AgroYa'), findsNothing);
      expect(find.text('Operador'), findsOneWidget);
      expect(
        tester.getSize(find.byType(EncabezadoDeMarca)).height,
        lessThan(normal),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('el botón del ingreso queda visible con el teclado cerrado y '
        'sobre el teclado al abrirlo', (tester) async {
      await _montar(tester, _loginCliente(), tamano: _chico);
      final cerrado = tester.getRect(find.byKey(const Key('login-ingresar')));
      expect(cerrado.bottom, lessThanOrEqualTo(_chico.height));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      final boton = tester.getRect(find.byKey(const Key('login-ingresar')));
      expect(boton.bottom, lessThanOrEqualTo(_chico.height - 300 + 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('el registro del operador con teclado conserva el formulario', (
      tester,
    ) async {
      await _montarRegistro(tester, _registro(), tamano: _chico);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      expect(find.byKey(const Key('registro-operador-lista')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (nombre, construir) in <(String, Widget Function())>[
      ('ingreso del cliente', _loginCliente),
      ('registro del cliente', _registroCliente),
      ('ingreso del operador', _puertaOperador),
      ('registro del operador', _registro),
    ]) {
      testWidgets('$nombre se lee con el texto al 200 %', (tester) async {
        await _montar(tester, construir(), tamano: _chico, escala: 2);
        expect(tester.takeException(), isNull);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
        addTearDown(tester.view.resetViewInsets);
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }

    final estadosDeMetodos = <String, CuentaSeguridadDemo Function()>{
      'un_metodo': () =>
          CuentaSeguridadDemo(metodosDeRecuperacionDemo: [CanalCodigo.correo]),
      'sin_metodos': () =>
          CuentaSeguridadDemo(metodosDeRecuperacionDemo: const []),
      'error': () =>
          CuentaSeguridadDemo(fallaMetodos: const CuentaSinConexion()),
    };
    for (final MapEntry(key: estado, value: repo) in estadosDeMetodos.entries) {
      testWidgets('golden recuperar acceso, $estado, cliente, claro', (
        tester,
      ) async {
        await _montar(
          tester,
          _recuperarCon(AppCuenta.cliente, repo()),
          tamano: _chico,
        );
        await _golden(tester, 'recuperar_${estado}_cliente_claro_360x640');
      });

      testWidgets('golden recuperar acceso, $estado, operador, oscuro', (
        tester,
      ) async {
        await _montar(
          tester,
          _recuperarCon(AppCuenta.proveedor, repo()),
          modo: ModoVisualCampo.oscuro,
          tamano: _chico,
        );
        await _golden(tester, 'recuperar_${estado}_operador_oscuro_360x640');
      });
    }

    for (final tamano in [_chico, _grande]) {
      final t = _tam(tamano);
      for (final (modo, nombre) in [
        (ModoVisualCampo.claro, 'claro'),
        (ModoVisualCampo.oscuro, 'oscuro'),
      ]) {
        testWidgets('golden ingreso del cliente, $nombre $t', (tester) async {
          await _montar(tester, _loginCliente(), modo: modo, tamano: tamano);
          await _golden(tester, 'ingreso_cliente_${nombre}_$t');
        });

        testWidgets('golden registro del cliente, paso 1, $nombre $t', (
          tester,
        ) async {
          await _montarRegistro(
            tester,
            _registroCliente(),
            modo: modo,
            tamano: tamano,
          );
          await _golden(tester, 'registro_cliente_${nombre}_$t');
        });

        testWidgets('golden «Ya tienes una cuenta», $nombre $t', (
          tester,
        ) async {
          await _montar(
            tester,
            _yaRegistrada(AppCuenta.cliente),
            modo: modo,
            tamano: tamano,
          );
          await _golden(tester, 'ya_registrada_cliente_${nombre}_$t');
          await _montar(
            tester,
            _yaRegistrada(AppCuenta.proveedor),
            modo: modo,
            tamano: tamano,
          );
          await _golden(tester, 'ya_registrada_operador_${nombre}_$t');
        });

        testWidgets('golden recuperar acceso, cliente y operador, $nombre $t', (
          tester,
        ) async {
          await _montar(
            tester,
            _recuperar(AppCuenta.cliente),
            modo: modo,
            tamano: tamano,
          );
          await _golden(tester, 'recuperar_cliente_${nombre}_$t');
          await _montar(
            tester,
            _recuperar(AppCuenta.proveedor),
            modo: modo,
            tamano: tamano,
          );
          await _golden(tester, 'recuperar_operador_${nombre}_$t');
        });
      }
    }
  });
}

/// Un registro con la cuenta creada, parado en [paso].
class _RegistroEnPaso extends RegistroCubit {
  _RegistroEnPaso(PasoRegistro paso)
    : super(
        acceso: _AccesoFalso(),
        drones: _DronesFalso(),
        selector: _Imagenes(),
        l10n: AppLocalizationsEs(),
      ) {
    emit(RegistroEstado(paso: paso));
  }
}

/// Un registro que ya terminó: muestra «Tu registro está en revisión».
class _RegistroTerminado extends RegistroCubit {
  _RegistroTerminado()
    : super(
        acceso: _AccesoFalso(),
        drones: _DronesFalso(),
        selector: _Imagenes(),
        l10n: AppLocalizationsEs(),
      ) {
    emit(const RegistroEstado(paso: PasoRegistro.listo));
  }
}
