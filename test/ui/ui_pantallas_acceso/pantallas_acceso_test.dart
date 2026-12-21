import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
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
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/acceso/presentation/contenido_acceso_cliente.dart';
import 'package:agroya/cliente/acceso/presentation/registro_celular_pantalla.dart';
import 'package:agroya/nucleo/auth/onboarding/onboarding_cubit.dart';
import 'package:agroya/nucleo/auth/onboarding/onboarding_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/cuenta_ya_registrada_pantalla.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/puerta_acceso.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/operador/acceso/presentation/contenido_acceso_operador.dart';
import 'package:agroya/operador/acceso/presentation/entrada_celular_pantalla.dart';
import 'package:agroya/operador/acceso/presentation/registro_cubit.dart';
import 'package:agroya/operador/acceso/presentation/registro_proveedor_pantalla.dart';
import 'package:agroya/nucleo/auth/presentation/pagina_acceso.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agroya/nucleo/auth/presentation/portada_acceso_pantalla.dart';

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
  ImagenesCampo.mandoRc,
  ImagenesCampo.operadorCargandoDron,
  ImagenesCampo.dronPreparacion,
  ImagenesCampo.portadaOperador,
  ImagenesCampo.portadaOperadorAncha,
  ImagenesCampo.simbolo,
  ImagenesCampo.simboloOscuro,
];

class _AccesoFalso implements AccesoOperador {
  @override
  Future<bool> onboardingVisto() async => true;

  @override
  Future<void> marcarOnboardingVisto() async {}

  @override
  Future<SesionProveedor?> sesionActual() async => null;

  @override
  Future<RegistroProveedorResultado> registrarConCelular(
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
    RepositoryProvider<AccesoCliente>.value(
      value: AccesoDemoCliente(almacenFijo(), latencia: Duration.zero),
      child: OnboardingPantalla(
        contenido: contenidoOnboardingCliente,
        marcarVisto: () async {},
        alTerminar: alTerminar ?? () {},
        alComenzar: alComenzar,
      ),
    );

/// La presentación del operador: la misma pantalla común con su contenido
/// (ADR 0060, fase 1b).
Widget _portadasOperador() => OnboardingPantalla(
  contenido: contenidoOnboardingOperador,
  marcarVisto: () async {},
  alTerminar: () {},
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
  // El registro del operador empieza por el nombre (ADR 0047).
  final nombre = find.byKey(const Key('paso-nombre-nombre'));
  if (nombre.evaluate().isNotEmpty) {
    await tester.enterText(
      find.descendant(of: nombre, matching: find.byType(EditableText)),
      'Ana',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('paso-nombre-apellido')),
        matching: find.byType(EditableText),
      ),
      'Rojas',
    );
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('paso-nombre-continuar')));
    await tester.tap(find.byKey(const Key('paso-nombre-continuar')));
    await tester.pumpAndSettle();
  }
  await verificarCelularEnRegistro(tester);
}

String _tam(Size t) => '${t.width.toInt()}x${t.height.toInt()}';

/// Lo que el operador necesita para su acceso, sin sesión.
Widget _conAccesoOperador(Widget child) => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<ConfiguracionDeApp>.value(value: configuracionOperador),
    RepositoryProvider<VerificacionCodigoRepositorio>.value(
      value: VerificacionCodigoDemo(),
    ),
    RepositoryProvider<AccesoOperador>.value(value: _AccesoFalso()),
    RepositoryProvider<RegistroDronesRepositorio>.value(value: _DronesFalso()),
    RepositoryProvider<SelectorImagen>.value(value: _Imagenes()),
  ],
  child: child,
);

/// La puerta de acceso común con el contenido del operador, sin sesión: tras
/// la splash, la portada.
Widget _puertaOperador() => _conAccesoOperador(
  PuertaAcceso<SesionProveedor>(
    acceso: _AccesoFalso(),
    entrada: (_, control) => EntradaCelularOperadorPantalla(control: control),
    // Como la app con el registro habilitado: la portada ofrece el alta.
    abrirRegistro: (_, _) {},
    dentro: (_, _) => const SizedBox(),
  ),
);

/// La entrada por celular del operador, como la muestra la puerta.
Widget _entradaOperador() => _conAccesoOperador(
  EntradaCelularOperadorPantalla(
    control: ControlAcceso<SesionProveedor>(
      alEntrar: (_) {},
      alRegistrado: () async {},
      alCrearCuenta: ({telefono, token}) {},
      alVolver: () {},
    ),
  ),
);

Widget _registro() => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<LegalRepositorio>.value(value: LegalDemo()),
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: CuentaSeguridadDemo(),
    ),
    RepositoryProvider<VerificacionCodigoRepositorio>.value(
      value: VerificacionCodigoDemo(),
    ),
  ],
  child: BlocProvider(
    create: (_) => RegistroCubit(
      acceso: _AccesoFalso(),
      drones: _DronesFalso(),
      selector: _Imagenes(),
      l10n: AppLocalizationsEs(),
    ),
    child: RegistroProveedorPantalla(
      alTerminar: () {},
      prerregistro: _PrerregistroFalso(),
    ),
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
      expect(find.text('Pagas lo acordado'), findsOneWidget);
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

    testWidgets('Ya tengo cuenta abre la entrada por celular', (tester) async {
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

    for (final tamano in [_chico, _grande]) {
      testWidgets('el enlace de capacidades se ve completo a ${tamano.width}', (
        tester,
      ) async {
        await _montar(tester, _portadas(), tamano: tamano);
        final texto = find.descendant(
          of: find.byKey(const Key('onboarding-capacidades')),
          matching: find.text('Qué puedes hacer'),
        );
        expect(texto, findsOneWidget);
        final render = tester.renderObject<RenderParagraph>(texto);
        expect(render.didExceedMaxLines, isFalse);
        // Una sola línea: sin cortar ni partir el texto.
        expect(render.size.height, lessThan(render.text.style!.fontSize! * 2));
        final caja = tester.getRect(texto);
        expect(caja.left, greaterThanOrEqualTo(0));
        expect(caja.right, lessThanOrEqualTo(tamano.width));
      });
    }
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

      testWidgets('portadas del operador, claro $t', (tester) async {
        await _montar(tester, _portadasOperador(), tamano: tamano);
        await _golden(tester, 'onboarding_operador_1_claro_$t');
        await tester.tap(find.byKey(const Key('onboarding-punto-1')));
        await tester.pump(const Duration(milliseconds: 50));
        await _golden(tester, 'onboarding_operador_2_claro_$t');
        await tester.tap(find.byKey(const Key('onboarding-punto-2')));
        await tester.pump(const Duration(milliseconds: 50));
        await _golden(tester, 'onboarding_operador_3_claro_$t');
        expect(tester.takeException(), isNull);
      });

      testWidgets('portadas del operador, oscuro $t', (tester) async {
        await _montar(
          tester,
          _portadasOperador(),
          tamano: tamano,
          modo: ModoVisualCampo.oscuro,
        );
        await _golden(tester, 'onboarding_operador_1_oscuro_$t');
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
              child: RegistroProveedorPantalla(
                alTerminar: () {},
                prerregistro: _PrerregistroFalso(),
              ),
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
            _puertaOperador(),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.byType(PortadaAccesoPantalla), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _golden(tester, 'portada_operador_${nombre}_$t');
        });

        testWidgets('entrada del operador, $nombre $t', (tester) async {
          await _montar(
            tester,
            _entradaOperador(),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.byKey(const Key('verificacion-celular')), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _golden(tester, 'entrada_operador_${nombre}_$t');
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
              child: RegistroProveedorPantalla(
                alTerminar: () {},
                prerregistro: _PrerregistroFalso(),
              ),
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

/// Entrada del cliente solo con el celular (ADR 0045, etapa 3).
Widget _entradaCliente() => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<AccesoCliente>.value(
      value: AccesoDemoCliente(almacenFijo(), latencia: Duration.zero),
    ),
    RepositoryProvider<LegalRepositorio>.value(value: LegalDemo()),
    RepositoryProvider<VerificacionCodigoRepositorio>.value(
      value: VerificacionCodigoDemo(),
    ),
  ],
  child: RegistroCelularPantalla.entrada(
    alEntrar: (_) {},
    alCrearCuenta: () {},
    prerregistro: const _SinPrerregistro(),
  ),
);

class _SinPrerregistro extends PrerregistroStore {
  const _SinPrerregistro();
  @override
  Future<Prerregistro?> leer() async => null;
}

Widget _yaRegistrada(AppCuenta app) =>
    CuentaYaRegistradaPantalla(app: app, alIniciarSesion: () {});

void _accesoConFotoDeFondo() {
  group('acceso como página completa', () {
    final pantallas = <String, (Widget Function(), RolApp)>{
      'entrada del cliente': (_entradaCliente, RolApp.cliente),
      'entrada del operador': (_entradaOperador, RolApp.operador),
      'registro del operador': (_registro, RolApp.operador),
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
          expect(find.byType(PaginaAcceso), findsOneWidget);
          final marca = tester.widget<EncabezadoDeMarca>(
            find.byType(EncabezadoDeMarca),
          );
          expect(marca.rol, rol);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('el ingreso no ofrece redes sociales', (tester) async {
      await _montar(tester, _entradaCliente(), tamano: _chico);
      for (final red in ['Google', 'Facebook', 'Apple']) {
        expect(find.textContaining(red), findsNothing);
      }
    });

    testWidgets('la marca de «Ya tienes una cuenta» queda al mismo margen en '
        'las dos apps, con la flecha en su propia fila', (tester) async {
      await _montar(tester, _yaRegistrada(AppCuenta.cliente), tamano: _chico);
      final margen = tester.getTopLeft(find.byType(EncabezadoDeMarca)).dx;
      for (final pantalla in [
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
      ('entrada del cliente', _entradaCliente),
      ('entrada del operador', _entradaOperador),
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

    for (final tamano in [_chico, _grande]) {
      final t = _tam(tamano);
      for (final (modo, nombre) in [
        (ModoVisualCampo.claro, 'claro'),
        (ModoVisualCampo.oscuro, 'oscuro'),
      ]) {
        testWidgets('golden entrada del cliente, $nombre $t', (tester) async {
          await _montar(tester, _entradaCliente(), modo: modo, tamano: tamano);
          await _golden(tester, 'entrada_cliente_${nombre}_$t');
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

class _PrerregistroFalso implements PrerregistroStore {
  Prerregistro? valor;
  @override
  Future<void> guardar({
    required String nombre,
    required String apellido,
  }) async => valor = Prerregistro(nombre: nombre, apellido: apellido);
  @override
  Future<Prerregistro?> leer() async => valor;
  @override
  Future<void> borrar() async => valor = null;
  @override
  Future<void> guardarTelefono(String telefono) async {}
}
