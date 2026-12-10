// Goldens del inicio del cliente (diseño 1b, fotográfico) en claro, con la
// fuente real, a 360 y 412 de ancho y con el texto al 200 %: con datos,
// cargando, sin solicitudes, sin conexión, con la cuenta sin aprobar y con la cuenta en espera.
//
// Se generan sobre la app real (`AppCliente`) con datos demo de reloj fijo y
// movimiento reducido. Regenerar:
//   bin/probar flutter test --update-goldens test/cliente/inicio/inicio_cliente_goldens_test.dart
//
// Solo corren en macOS: el render de texto difiere en Linux (CI).

import 'dart:io' show Platform;

import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/cliente/cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/cliente/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/cliente/inicio/domain/inicio_cliente_repositorio.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../dobles_cliente.dart';

const _chico = Size(360, 780);
const _grande = Size(412, 915);

const _imagenes = [
  ImagenesCampo.dronMontana,
  ImagenesCampo.cultivoSoya,
  ImagenesCampo.cultivoTrigo,
  ImagenesCampo.cultivoMaiz,
  ImagenesCampo.cultivoGenerico,
];

Future<void> _cargarFuente(String familia, String ruta) async {
  final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
  await cargador.load();
}

Future<void> _abrir(
  WidgetTester tester, {
  InicioClienteRepositorio? inicio,
  EstadoCuentaRepositorio? estadoCuenta,
  Size tamano = _chico,
  double escala = 1,
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  final plataforma = tester.platformDispatcher;
  plataforma.textScaleFactorTestValue = escala;
  plataforma.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
    disableAnimations: true,
  );
  addTearDown(() {
    tester.view.reset();
    plataforma.clearAllTestValues();
  });
  await tester.pumpWidget(
    AppCliente(
      dependencias: dependenciasDePrueba(
        inicio: inicio,
        estadoCuenta: estadoCuenta,
      ),
    ),
  );
  await tester.runAsync(() async {
    final contexto = tester.element(find.byType(MaterialApp));
    for (final imagen in _imagenes) {
      await precacheImage(AssetImage(imagen), contexto);
    }
  });
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _comparar(String nombre) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/$nombre.png'),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _cargarFuente('Manrope', 'assets/fonts/Manrope.ttf');
    await _cargarFuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await _cargarFuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  final saltar = !Platform.isMacOS;

  const variantes = [
    ('claro_360', _chico, 1.0),
    ('claro_412', _grande, 1.0),
    ('claro_360_texto200', _chico, 2.0),
  ];

  for (final (nombre, tamano, escala) in variantes) {
    testWidgets('con datos, $nombre', skip: saltar, (tester) async {
      await _abrir(tester, tamano: tamano, escala: escala);
      await _comparar('inicio_$nombre');
    });

    testWidgets('cargando, $nombre', skip: saltar, (tester) async {
      await _abrir(
        tester,
        inicio: InicioControlado.pendiente(),
        tamano: tamano,
        escala: escala,
      );
      await _comparar('inicio_cargando_$nombre');
    });
  }

  testWidgets('con datos, desplazado al final', skip: saltar, (tester) async {
    await _abrir(tester);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -600),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await _comparar('inicio_abajo_claro_360');
  });

  testWidgets('sin solicitudes', skip: saltar, (tester) async {
    await _abrir(
      tester,
      inicio: InicioControlado.fijo(const ResumenInicio(nombre: 'Ana')),
    );
    await _comparar('inicio_vacio_claro_360');
  });

  testWidgets('sin conexión', skip: saltar, (tester) async {
    await _abrir(
      tester,
      inicio: InicioControlado(() => Stream.error(const InicioSinConexion())),
    );
    await _comparar('inicio_sin_conexion_claro_360');
  });

  testWidgets('cuenta sin aprobar', skip: saltar, (tester) async {
    await _abrir(
      tester,
      inicio: InicioControlado.fijo(
        const ResumenInicio(
          nombre: 'Ana',
          estadoCuenta: EstadoCuentaCliente.pendiente,
        ),
      ),
    );
    await _comparar('inicio_no_aprobada_claro_360');
  });

  testWidgets('cuenta en espera', skip: saltar, (tester) async {
    await _abrir(tester, estadoCuenta: const EstadoCuentaDemo(enEspera: true));
    await _comparar('inicio_en_espera_claro_360');
  });
}
