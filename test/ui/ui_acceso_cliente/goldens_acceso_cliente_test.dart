// Goldens del acceso y del inicio del cliente: splash, presentación,
// ingreso, registro e inicio, en claro y oscuro, con sus estados (carga,
// vacío, error), a texto 200 % y en iPad.
//
// Se generan con el motor de Flutter sobre la app real (`AppCliente`) y
// repositorios demo de reloj fijo. Regenerar:
//   flutter test --update-goldens test/ui/ui_acceso_cliente
//
// Solo corren en macOS: el render de texto difiere en Linux (CI).

import 'dart:io' show Platform;

import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/cliente/inicio/domain/inicio_cliente_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/ui/componentes/insignia_camara_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../cliente/dobles_cliente.dart';

const _telefono = Size(390, 844);
const _telefonoChico = Size(360, 640);
const _ipadHorizontal = Size(1194, 834);
const _ipadVertical = Size(834, 1194);

Future<void> _cargarFuente(String familia, String ruta) async {
  final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
  await cargador.load();
}

const _imagenes = [
  ImagenesCampo.logoVertical,
  ImagenesCampo.logoVerticalOscuro,
  ImagenesCampo.simbolo,
  ImagenesCampo.simboloOscuro,
  ImagenesCampo.dronPulverizando,
  ImagenesCampo.dronPulverizandoVertical,
  ImagenesCampo.equipoDron,
  ImagenesCampo.dronAgrasT50,
];

/// Abre la app con [dependencias] en el tamaño, tema y escala pedidos, con
/// movimiento reducido (las animaciones quedan en su estado final).
Future<void> _abrir(
  WidgetTester tester,
  DependenciasCliente dependencias, {
  Size tamano = _telefono,
  bool oscuro = false,
  double escala = 1,
}) async {
  final proporcion = tamano.width >= 600 ? 1.0 : 2.0;
  tester.view.physicalSize = tamano * proporcion;
  tester.view.devicePixelRatio = proporcion;
  final plataforma = tester.platformDispatcher;
  plataforma.platformBrightnessTestValue = oscuro
      ? Brightness.dark
      : Brightness.light;
  plataforma.textScaleFactorTestValue = escala;
  plataforma.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
    disableAnimations: true,
  );
  addTearDown(() {
    tester.view.reset();
    plataforma.clearAllTestValues();
  });

  await tester.pumpWidget(AppCliente(dependencias: dependencias));
  // Las fotos y el logo se decodifican fuera del reloj falso del test.
  await tester.runAsync(() async {
    final contexto = tester.element(find.byType(MaterialApp));
    for (final imagen in _imagenes) {
      await precacheImage(AssetImage(imagen), contexto);
    }
  });
  await _asentar(tester);
}

/// Avanza lo suficiente para que terminen splash y fundidos. No se usa
/// `pumpAndSettle`: con un repositorio pendiente no hay nada que asentar.
Future<void> _asentar(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Decodifica las fotos que ya están en pantalla (la destacada y las de «Mis
/// campos»): sin esto salían o no según cuánto tardara cada carga.
Future<void> _decodificarFotos(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate().toList()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await _asentar(tester);
}

Future<void> _comparar(WidgetTester tester, String nombre) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/$nombre.png'),
);

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.tap(objetivo);
  await _asentar(tester);
}

Future<void> _irAlRegistro(WidgetTester tester) =>
    _tocar(tester, find.byKey(const Key('entrada-crear-cuenta')));

/// Sin sesión, la app abre en la portada compartida (ADR 0047): «Ingresar»
/// lleva a la entrada por celular.
Future<void> _ingresar(WidgetTester tester) =>
    _tocar(tester, find.byKey(const Key('portada-cliente-entrar')));

/// Acceso demo cuyo registro falla por falta de red.
class _RegistroSinRed extends AccesoDemoCliente {
  _RegistroSinRed(super.almacen)
    : super(latencia: Duration.zero, onboardingVisto: true);

  @override
  Future<RegistroClienteResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async => throw const RegistroSinConexion();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _cargarFuente('Manrope', 'assets/fonts/Manrope.ttf');
    await _cargarFuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await _cargarFuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  final saltar = !Platform.isMacOS;

  DependenciasCliente primerUso() => dependenciasDePrueba(primerUso: true);
  DependenciasCliente sinSesion() => dependenciasDePrueba(
    acceso: AccesoDemoCliente(
      almacenFijo(),
      latencia: Duration.zero,
      onboardingVisto: true,
    ),
  );

  for (final oscuro in [false]) {
    final modo = oscuro ? 'oscuro' : 'claro';

    group('teléfono, modo $modo', () {
      testWidgets('splash', skip: saltar, (tester) async {
        await _abrir(
          tester,
          dependenciasDePrueba(acceso: AccesoPendiente()),
          oscuro: oscuro,
        );
        await _comparar(tester, 'splash_$modo');
      });

      testWidgets('presentación, los tres pasos', skip: saltar, (tester) async {
        await _abrir(tester, primerUso(), oscuro: oscuro);
        await _comparar(tester, 'onboarding_1_$modo');
        await _tocar(tester, find.byKey(const Key('onboarding-punto-1')));
        // Las portadas 2 y 3 solo cambian collage y texto: con el modo claro
        // alcanza y el repositorio no carga más fotos.
        if (!oscuro) await _comparar(tester, 'onboarding_2_$modo');
        await _tocar(tester, find.byKey(const Key('onboarding-punto-2')));
        if (!oscuro) await _comparar(tester, 'onboarding_3_$modo');
      });

      testWidgets('entrada solo con el correo', skip: saltar, (tester) async {
        await _abrir(tester, sinSesion(), oscuro: oscuro);
        await _comparar(tester, 'portada_$modo');
        await _ingresar(tester);
        await _comparar(tester, 'entrada_$modo');
      });

      testWidgets('registro a medias: continuar', skip: saltar, (tester) async {
        SharedPreferences.setMockInitialValues({
          PrerregistroStore.claveNombre: 'Ana',
          PrerregistroStore.claveApellido: 'Roca',
          PrerregistroStore.claveTelefono: '+59171234567',
        });
        await _abrir(tester, sinSesion(), oscuro: oscuro);
        await _comparar(tester, 'retomar_registro_$modo');
      });

      testWidgets('registro: nombre y falla del servidor', skip: saltar, (
        tester,
      ) async {
        await _abrir(
          tester,
          dependenciasDePrueba(acceso: _RegistroSinRed(almacenFijo())),
          oscuro: oscuro,
        );
        await _ingresar(tester);
        await _irAlRegistro(tester);
        await _comparar(tester, 'registro_$modo');

        // Nombre con las casillas legales, celular y código: el servidor responde
        // sin conexión y la pantalla ofrece «Reintentar».
        await tester.enterText(
          find.byKey(const Key('paso-nombre-nombre')),
          'Ana',
        );
        await tester.enterText(
          find.byKey(const Key('paso-nombre-apellido')),
          'Roca Vaca',
        );
        await tester.pump();
        await _tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
        await _tocar(
          tester,
          find.descendant(
            of: find.byKey(const Key('registro-acepta-legal')),
            matching: find.byType(Checkbox),
          ),
        );
        await _tocar(tester, find.byKey(const Key('paso-nombre-continuar')));
        await tester.enterText(
          find.byKey(const Key('paso-celular-correo')),
          'ana@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('registro-otro-celular')),
          '77123456',
        );
        await tester.enterText(
          find.byKey(const Key('registro-cedula')),
          '1234567 LP',
        );
        await tester.pump();
        await _tocar(tester, find.byKey(const Key('paso-celular-enviar')));
        await tester.enterText(
          find.byKey(const Key('campo-codigo-celular')),
          VerificacionCodigoDemo.codigoValido,
        );
        await tester.pump();
        await _asentar(tester);
        await _comparar(tester, 'registro_falla_$modo');
      });

      testWidgets('inicio: con servicios', skip: saltar, (tester) async {
        await _abrir(tester, dependenciasDePrueba(), oscuro: oscuro);
        await _decodificarFotos(tester);
        await _comparar(tester, 'inicio_$modo');
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -620),
        );
        await _asentar(tester);
        await _decodificarFotos(tester);
        await _comparar(tester, 'inicio_abajo_$modo');
      });

      testWidgets('inicio: cargando', skip: saltar, (tester) async {
        await _abrir(
          tester,
          dependenciasDePrueba(inicio: InicioControlado.pendiente()),
          oscuro: oscuro,
        );
        await _comparar(tester, 'inicio_cargando_$modo');
      });

      testWidgets('inicio: sin servicios', skip: saltar, (tester) async {
        await _abrir(
          tester,
          dependenciasDePrueba(
            inicio: InicioControlado.fijo(const ResumenInicio(nombre: 'Ana')),
          ),
          oscuro: oscuro,
        );
        await _comparar(tester, 'inicio_vacio_$modo');
      });

      testWidgets('inicio: sin conexión', skip: saltar, (tester) async {
        await _abrir(
          tester,
          dependenciasDePrueba(
            inicio: InicioControlado(
              () => Stream.error(const InicioSinConexion()),
            ),
          ),
          oscuro: oscuro,
        );
        await _comparar(tester, 'inicio_sin_conexion_$modo');
      });
    });
  }

  group('texto al 200 % en 360 x 640', () {
    testWidgets('presentación', skip: saltar, (tester) async {
      await _abrir(tester, primerUso(), tamano: _telefonoChico, escala: 2);
      await _comparar(tester, 'onboarding_1_texto200');
    });

    testWidgets('entrada y registro', skip: saltar, (tester) async {
      await _abrir(tester, sinSesion(), tamano: _telefonoChico, escala: 2);
      await _comparar(tester, 'portada_texto200');
      await _ingresar(tester);
      await _comparar(tester, 'entrada_texto200');
      await _irAlRegistro(tester);
      await _comparar(tester, 'registro_texto200');
    });

    testWidgets('inicio', skip: saltar, (tester) async {
      await _abrir(
        tester,
        dependenciasDePrueba(),
        tamano: _telefonoChico,
        escala: 2,
      );
      await _comparar(tester, 'inicio_texto200');
    });
  });

  group('iPad', () {
    testWidgets('horizontal: presentación, entrada e inicio', skip: saltar, (
      tester,
    ) async {
      await _abrir(tester, primerUso(), tamano: _ipadHorizontal);
      await _comparar(tester, 'ipad_h_onboarding_1');
      await _tocar(tester, find.byKey(const Key('onboarding-saltar')));
      await _comparar(tester, 'ipad_h_entrada');
      await tester.enterText(
        find.byKey(const Key('paso-celular-correo')),
        'ana@example.com',
      );
      await tester.pump();
      await _tocar(tester, find.byKey(const Key('paso-celular-enviar')));
      await tester.enterText(
        find.byKey(const Key('campo-codigo-celular')),
        VerificacionCodigoDemo.codigoValido,
      );
      await tester.pump();
      await _asentar(tester);
      await _decodificarFotos(tester);
      await _comparar(tester, 'ipad_h_inicio');
    });

    testWidgets('vertical: presentación, registro e inicio', skip: saltar, (
      tester,
    ) async {
      await _abrir(tester, primerUso(), tamano: _ipadVertical);
      await _comparar(tester, 'ipad_v_onboarding_1');
      await _tocar(tester, find.byKey(const Key('onboarding-saltar')));
      await _irAlRegistro(tester);
      await _comparar(tester, 'ipad_v_registro');
    });

    testWidgets('vertical: inicio', skip: saltar, (tester) async {
      await _abrir(tester, dependenciasDePrueba(), tamano: _ipadVertical);
      await _decodificarFotos(tester);
      await _comparar(tester, 'ipad_v_inicio');
    });
  });

  group('inicio: insignia de cámara', () {
    for (final (oscuro, tamano, escala) in [
      (false, _telefonoChico, 2.0),
      (true, const Size(412, 915), 1.0),
    ]) {
      final nombre =
          'insignia_camara_${oscuro ? 'oscuro' : 'claro'}_'
          '${tamano.width.toInt()}_x${escala.toInt()}';
      testWidgets(nombre, skip: saltar, (tester) async {
        // La app del cliente sigue el tema elegido, no el del sistema.
        SharedPreferences.setMockInitialValues({
          'tema_visual': oscuro ? 'oscuro' : 'claro',
        });
        await _abrir(
          tester,
          dependenciasDePrueba(),
          tamano: tamano,
          oscuro: oscuro,
          escala: escala,
        );
        expect(find.byType(InsigniaCamaraCampo), findsOneWidget);
        await _decodificarFotos(tester);
        await _comparar(tester, nombre);
      });
    }
  });
}
