import 'package:agrocom_field/l10n/app_localizations_es.dart';
// Pantallas 01 a 05 del plan 02 (portadas, elegir rol, datos personales y
// equipo): comportamiento y goldens en claro y oscuro (cliente) y en modo
// campo (piloto), a ancho de teléfono chico y grande, con la fuente real.
//
// Regenerar: flutter test --update-goldens test/ui/ui_pantallas_acceso
// Los goldens solo se comparan en macOS; en otra plataforma la prueba monta
// cada pantalla y falla ante un desborde.

import 'dart:io' show Platform;

import 'package:agrocom_field/cliente/acceso/data/acceso_demo.dart';
import 'package:agrocom_field/cliente/acceso/domain/acceso_repositorio.dart'
    hide MotivoFalloAcceso;
import 'package:agrocom_field/cliente/acceso/presentation/login_cliente_pantalla.dart';
import 'package:agrocom_field/cliente/acceso/presentation/onboarding_cubit.dart';
import 'package:agrocom_field/cliente/acceso/presentation/onboarding_pantalla.dart';
import 'package:agrocom_field/cliente/acceso/presentation/registro_cliente_pantalla.dart';
import 'package:agrocom_field/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agrocom_field/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agrocom_field/nucleo/auth/cuenta/presentation/cuenta_ya_registrada_pantalla.dart';
import 'package:agrocom_field/nucleo/auth/cuenta/presentation/recuperar_acceso_pantalla.dart';
import 'package:agrocom_field/nucleo/camara/selector_imagen.dart';
import 'package:agrocom_field/nucleo/legal/data/legal_demo.dart';
import 'package:agrocom_field/nucleo/legal/domain/legal.dart';
import 'package:agrocom_field/nucleo/marketplace/acceso/presentation/elegir_rol_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/acceso/domain/acceso_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/acceso/presentation/acceso_cubit.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/acceso/presentation/acceso_pantallas.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/acceso/presentation/portada_piloto_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/acceso/presentation/registro_cubit.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/acceso/presentation/registro_proveedor_pantalla.dart';
import 'package:agrocom_field/nucleo/ui/imagenes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agrocom_field/l10n/app_localizations.dart';

import '../../cliente/dobles_cliente.dart';

const _chico = Size(360, 640);
const _grande = Size(412, 915);

final bool _conGoldens = Platform.isMacOS;

const _fotos = [
  ImagenesCampo.dronAgrasT50,
  ImagenesCampo.dronPulverizando,
  ImagenesCampo.dronPulverizandoVertical,
  ImagenesCampo.equipoDron,
  ImagenesCampo.portadaPiloto,
  ImagenesCampo.portadaPilotoAncha,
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

String _tam(Size t) => '${t.width.toInt()}x${t.height.toInt()}';

/// La puerta de acceso del piloto, sin sesión: la portada o el ingreso.
Widget _puertaPiloto({bool conPortada = false}) => MultiRepositoryProvider(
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

Widget _registro() => RepositoryProvider<LegalRepositorio>.value(
  value: LegalDemo(),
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

  group('04 registro del cliente · asociar a una empresa', () {
    Widget registro() => MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AccesoRepositorio>.value(
          value: AccesoDemo(almacenFijo(), latencia: Duration.zero),
        ),
        RepositoryProvider<LegalRepositorio>.value(value: LegalDemo()),
      ],
      child: RegistroClientePantalla(alEntrar: (_) {}, alVolver: () {}),
    );

    testWidgets(
      '«Asociar a una empresa» pide razón social, NIT y cargo; sin él no',
      (tester) async {
        await _montar(tester, registro());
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

    testWidgets('Empresa: golden claro', (tester) async {
      for (final modo in [ModoVisualCampo.claro]) {
        await _montar(tester, registro(), modo: modo, tamano: _chico);
        await tester.ensureVisible(find.byKey(const Key('registro-empresa')));
        await tester.tap(find.byKey(const Key('registro-empresa')));
        await tester.pump(const Duration(milliseconds: 50));
        await _golden(tester, 'registro_cliente_empresa_${modo.name}_360x640');
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('03 elegir rol · comportamiento', () {
    testWidgets('ofrece solo Cliente y Piloto y cambia el botón', (
      tester,
    ) async {
      RolElegido? elegido;
      await _montar(
        tester,
        ElegirRolPantalla(
          alContinuar: (r) => elegido = r,
          alTenerCuenta: () {},
        ),
      );
      expect(find.text('Auxiliar'), findsNothing);
      expect(find.text('Cliente'), findsOneWidget);
      expect(find.text('Piloto'), findsOneWidget);
      expect(find.text('Continuar como cliente'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rol-piloto')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Continuar como piloto'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rol-continuar')));
      expect(elegido, RolElegido.piloto);
    });

    testWidgets('el botón avisa que está en curso mientras carga', (
      tester,
    ) async {
      await _montar(
        tester,
        ElegirRolPantalla(
          alContinuar: (_) {},
          alTenerCuenta: () {},
          cargando: true,
        ),
      );
      expect(find.bySemanticsLabel(RegExp('en curso')), findsOneWidget);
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

      for (final (modo, nombre) in [
        (ModoVisualCampo.claro, 'claro'),
        (ModoVisualCampo.oscuro, 'campo'),
      ]) {
        testWidgets('elegir rol, $nombre $t', (tester) async {
          await _montar(
            tester,
            ElegirRolPantalla(alContinuar: (_) {}, alTenerCuenta: () {}),
            modo: modo,
            tamano: tamano,
          );
          await _golden(tester, 'rol_${nombre}_$t');
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('registro del piloto: datos y equipo, campo $t', (
        tester,
      ) async {
        await _montar(
          tester,
          _registro(),
          modo: ModoVisualCampo.oscuro,
          tamano: tamano,
        );
        expect(find.text('1 de 4'), findsOneWidget);
        await _golden(tester, 'registro_datos_campo_$t');
        expect(tester.takeException(), isNull);
      });

      testWidgets('registro del piloto: datos, claro $t', (tester) async {
        await _montar(tester, _registro(), tamano: tamano);
        await _golden(tester, 'registro_datos_claro_$t');
        expect(tester.takeException(), isNull);
      });
    }

    for (final (modo, nombre) in [
      (ModoVisualCampo.oscuro, 'campo'),
      (ModoVisualCampo.claro, 'claro'),
    ]) {
      testWidgets('registro del piloto: equipo (paso 3), $nombre', (
        tester,
      ) async {
        await _montar(tester, _registro(), modo: modo);
        Future<void> escribir(String etiqueta, String valor) async {
          await tester.pump(const Duration(milliseconds: 300));
          // La lista es perezosa y la hoja deja menos alto: se baja hasta
          // construir el campo.
          await tester.scrollUntilVisible(
            find.bySemanticsLabel(etiqueta),
            120,
            scrollable: find
                .descendant(
                  of: find.byKey(const Key('registro-piloto-lista')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.enterText(find.bySemanticsLabel(etiqueta), valor);
        }

        Future<void> fecha(String etiqueta) async {
          // El campo va bajo `IgnorePointer`: abre el calendario la fila.
          final campo = find
              .ancestor(of: find.text(etiqueta), matching: find.byType(InkWell))
              .first;
          await tester.pump(const Duration(milliseconds: 200));
          await tester.ensureVisible(campo);
          tester.widget<InkWell>(campo).onTap!();
          await tester.pump(const Duration(milliseconds: 300));
          final dialogo = find.byType(DatePickerDialog);
          expect(dialogo, findsOneWidget);
          await tester.tap(
            find
                .descendant(of: dialogo, matching: find.byType(TextButton))
                .last,
          );
          await tester.pump(const Duration(milliseconds: 300));
        }

        Future<void> continuar() async {
          final boton = find.text('Continuar');
          await tester.ensureVisible(boton);
          await tester.tap(boton);
          await tester.pump(const Duration(milliseconds: 100));
        }

        await escribir('Nombres', 'Rodrigo');
        await escribir('Apellidos', 'Suárez Roca');
        await escribir('Carnet de identidad', '7654321');
        await fecha('Fecha de nacimiento');
        await escribir('Teléfono', '71234567');
        await escribir('Usuario', 'rodrigo.suarez');
        await escribir('Contraseña', 'segura1234');
        await escribir('Correo de respaldo', 'rodrigo.suarez@correo.bo');
        await continuar();
        expect(find.text('2 de 4'), findsOneWidget);
        await escribir('Número de licencia de piloto (opcional)', 'LIC-2291');
        await fecha('Vence el (opcional)');
        await escribir('Categoría de habilitación (opcional)', 'AGRO-2');
        await continuar();
        expect(find.text('3 de 4'), findsOneWidget);
        tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byKey(const Key('registro-piloto-lista')),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position
            .jumpTo(0);
        await tester.pump();
        expect(find.text('Tu equipo'), findsOneWidget);
        await _golden(tester, 'registro_equipo_${nombre}_412x915');
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('acceso del piloto · goldens', () {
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
        testWidgets('portada del piloto, $nombre $t', (tester) async {
          await _montar(
            tester,
            _puertaPiloto(conPortada: true),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.byType(PortadaPilotoPantalla), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _golden(tester, 'portada_piloto_${nombre}_$t');
        });

        testWidgets('ingreso del piloto, $nombre $t', (tester) async {
          await _montar(
            tester,
            _puertaPiloto(),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.text('Ingresa a tu cuenta'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _golden(tester, 'ingreso_piloto_${nombre}_$t');
        });

        testWidgets('registro del piloto, paso 1, $nombre $t', (tester) async {
          await _montar(
            tester,
            _registro(),
            modo: modo,
            tamano: tamano,
            escala: escala,
          );
          expect(find.textContaining('1 de 4'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _golden(tester, 'registro_piloto_${nombre}_$t');
        });
      }
    }

    testWidgets('registro del piloto en revisión, claro y oscuro', (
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
        await _golden(tester, 'registro_piloto_revision_${nombre}_360x640');
      }
    });
  });

  _accesoConFotoDeFondo();
}

/// La foto de fondo de [ruta] en pantalla (con o sin `cacheWidth`).
Finder _foto(String ruta) => find.byWidgetPredicate((w) {
  if (w is! Image) return false;
  var proveedor = w.image;
  if (proveedor is ResizeImage) proveedor = proveedor.imageProvider;
  return proveedor is AssetImage && proveedor.assetName == ruta;
});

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
  ],
  child: RegistroClientePantalla(alEntrar: (_) {}, alVolver: () {}),
);

Widget _recuperar(AppCuenta app) =>
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: CuentaSeguridadDemo(),
      child: RecuperarAccesoPantalla(app: app),
    );

Widget _yaRegistrada(AppCuenta app) => CuentaYaRegistradaPantalla(
  app: app,
  alIniciarSesion: () {},
  alRecuperarAcceso: () {},
);

void _accesoConFotoDeFondo() {
  group('acceso con foto de fondo', () {
    final pantallas = <String, (Widget Function(), String)>{
      'ingreso del cliente': (_loginCliente, ImagenesCampo.perfilCliente),
      'registro del cliente': (_registroCliente, ImagenesCampo.perfilCliente),
      'ingreso del piloto': (_puertaPiloto, ImagenesCampo.portadaPiloto),
      'registro del piloto': (_registro, ImagenesCampo.portadaPiloto),
      'recuperar acceso del cliente': (
        () => _recuperar(AppCuenta.cliente),
        ImagenesCampo.perfilCliente,
      ),
      'recuperar acceso del piloto': (
        () => _recuperar(AppCuenta.proveedor),
        ImagenesCampo.portadaPiloto,
      ),
      'cuenta ya registrada del cliente': (
        () => _yaRegistrada(AppCuenta.cliente),
        ImagenesCampo.perfilCliente,
      ),
      'cuenta ya registrada del piloto': (
        () => _yaRegistrada(AppCuenta.proveedor),
        ImagenesCampo.portadaPiloto,
      ),
    };

    for (final MapEntry(key: nombre, value: (construir, foto))
        in pantallas.entries) {
      for (final modo in ModoVisualCampo.values) {
        testWidgets('$nombre lleva su foto de fondo, ${modo.name}', (
          tester,
        ) async {
          await _montar(tester, construir(), modo: modo, tamano: _chico);
          expect(_foto(foto), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('la foto no se mueve ni se deforma con el teclado abierto', (
      tester,
    ) async {
      await _montar(tester, _loginCliente(), tamano: _chico);
      final antes = tester.getRect(_foto(ImagenesCampo.perfilCliente));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      expect(tester.getRect(_foto(ImagenesCampo.perfilCliente)), antes);
      // El formulario sigue a la vista, por encima del teclado.
      await tester.ensureVisible(find.byKey(const Key('login-ingresar')));
      await tester.pump();
      final boton = tester.getRect(find.byKey(const Key('login-ingresar')));
      expect(boton.bottom, lessThanOrEqualTo(_chico.height - 300 + 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('el registro del piloto con teclado conserva el formulario', (
      tester,
    ) async {
      await _montar(tester, _registro(), tamano: _chico);
      final antes = tester.getRect(_foto(ImagenesCampo.portadaPiloto));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      expect(tester.getRect(_foto(ImagenesCampo.portadaPiloto)), antes);
      expect(find.byKey(const Key('registro-piloto-lista')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (nombre, construir) in <(String, Widget Function())>[
      ('ingreso del cliente', _loginCliente),
      ('registro del cliente', _registroCliente),
      ('ingreso del piloto', _puertaPiloto),
      ('registro del piloto', _registro),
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
        testWidgets('golden ingreso del cliente, $nombre $t', (tester) async {
          await _montar(tester, _loginCliente(), modo: modo, tamano: tamano);
          await _golden(tester, 'ingreso_cliente_${nombre}_$t');
        });

        testWidgets('golden registro del cliente, paso 1, $nombre $t', (
          tester,
        ) async {
          await _montar(tester, _registroCliente(), modo: modo, tamano: tamano);
          await _golden(tester, 'registro_cliente_${nombre}_$t');
        });

        testWidgets('golden recuperar acceso, cliente y piloto, $nombre $t', (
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
          await _golden(tester, 'recuperar_piloto_${nombre}_$t');
        });
      }
    }
  });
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
