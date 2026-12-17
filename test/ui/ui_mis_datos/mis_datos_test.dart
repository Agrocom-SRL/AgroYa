// «Mis datos» en las dos apps: abre siempre (cuenta aprobada o sin aprobar),
// estados de error y sin red, y goldens a 360 y 412 con texto x1 y x2.
// La comparación contra el golden solo corre en macOS.

import 'dart:io' show Platform;

import 'package:agroya/cliente/cuenta/data/mapeo_mis_datos.dart';
import 'package:agroya/cliente/cuenta/data/mis_datos_demo.dart';
import 'package:agroya/cliente/cuenta/domain/mis_datos_repositorio.dart';
import 'package:agroya/cliente/cuenta/presentation/mis_datos_pantalla.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/cuenta/data/mapeo_mis_datos.dart';
import 'package:agroya/operador/cuenta/data/mis_datos_demo.dart';
import 'package:agroya/operador/cuenta/domain/mis_datos_repositorio.dart';
import 'package:agroya/operador/cuenta/presentation/mis_datos_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

final bool _conGoldens = Platform.isMacOS;

class _ClienteFalso implements MisDatosClienteRepositorio {
  _ClienteFalso(this._leer);
  final Future<MisDatos> Function() _leer;
  @override
  Future<MisDatos> cargar() => _leer();
}

class _ProveedorFalso implements MisDatosProveedorRepositorio {
  _ProveedorFalso(this._leer);
  final Future<MisDatos> Function() _leer;
  @override
  Future<MisDatos> cargar() => _leer();
}

Future<void> _montar(
  WidgetTester tester,
  Widget pantalla, {
  required ModoVisualCampo modo,
  required List<RepositoryProvider> repos,
  Size tamano = const Size(412, 915),
  double escala = 1,
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: repos,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(modo: modo),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: pantalla,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

List<RepositoryProvider> _repos(Object datos) => [
  if (datos is MisDatosClienteRepositorio)
    RepositoryProvider<MisDatosClienteRepositorio>.value(value: datos),
  if (datos is MisDatosProveedorRepositorio)
    RepositoryProvider<MisDatosProveedorRepositorio>.value(value: datos),
  RepositoryProvider<DatosPersonalesRepositorio>.value(
    value: DatosPersonalesDemo(
      const DatosPersonales(nombreCompleto: 'Hugo Antelo'),
      latencia: Duration.zero,
    ),
  ),
];

MisDatos _clienteSinAprobar() => mapearMisDatosCliente(
  {'name': 'Hugo Antelo', 'username': 'hugo.antelo'},
  {'tipo': 'persona', 'estado': 'pendiente'},
);

MisDatos _proveedorSinAprobar() => mapearMisDatosProveedor(
  {'name': 'Mamani Agroservicios', 'username': 'mamani'},
  {'tipo': 'independiente', 'razon_social': 'Mamani', 'estado': 'pendiente'},
);

void main() {
  setUpAll(() async {
    Future<void> fuente(String familia, String ruta) async {
      final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
      await cargador.load();
    }

    await fuente('Manrope', 'assets/fonts/Manrope.ttf');
    await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  group('cliente', () {
    testWidgets('cuenta aprobada: muestra los datos y los candados', (t) async {
      await _montar(
        t,
        const MisDatosClientePantalla(),
        modo: ModoVisualCampo.claro,
        repos: _repos(MisDatosClienteDemo()),
        tamano: const Size(412, 2400),
      );
      expect(find.text('Mis datos'), findsOneWidget);
      expect(find.text('Hugo'), findsOneWidget);
      expect(find.text('Antelo Vaca'), findsOneWidget);
      expect(find.text('Cédula de identidad'), findsOneWidget);
      expect(find.text('hugo.antelo@example.com'), findsOneWidget);
      expect(find.text('15 de septiembre de 2026'), findsOneWidget);
      expect(find.text('+591 7712 3456'), findsOneWidget);
      expect(find.text('Aprobada: ya puedes operar'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsWidgets);
      // «Editar perfil» lleva a los datos personales (ADR 0051).
      expect(find.byKey(const Key('mis-datos-editar')), findsOneWidget);
    });

    testWidgets('cuenta sin aprobar: la página abre igual', (t) async {
      await _montar(
        t,
        const MisDatosClientePantalla(),
        modo: ModoVisualCampo.claro,
        repos: _repos(_ClienteFalso(() async => _clienteSinAprobar())),
      );
      expect(find.textContaining('En revisión'), findsOneWidget);
      expect(find.text('Sin registrar'), findsWidgets);
    });

    testWidgets('cuenta en eliminación: estado propio con salida', (t) async {
      await _montar(
        t,
        const MisDatosClientePantalla(),
        modo: ModoVisualCampo.claro,
        repos: _repos(
          _ClienteFalso(
            () => Future.error(
              const OperacionRechazada(
                'x',
                codigo: 403,
                motivo: 'cuenta_en_eliminacion',
              ),
            ),
          ),
        ),
      );
      expect(
        find.text('Tu cuenta está en proceso de eliminación'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('mis-datos-eliminacion-salir')), findsOne);
      expect(find.text('No pudimos cargar tus datos'), findsNothing);
    });

    testWidgets('error con reintento y sin red', (t) async {
      var falla = true;
      await _montar(
        t,
        const MisDatosClientePantalla(),
        modo: ModoVisualCampo.claro,
        repos: _repos(
          _ClienteFalso(() async {
            if (falla) throw const SinConexion();
            return _clienteSinAprobar();
          }),
        ),
      );
      expect(find.text('No pudimos cargar tus datos'), findsOneWidget);
      expect(find.textContaining('Sin conexión'), findsWidgets);
      falla = false;
      await t.tap(find.text('Reintentar ahora'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Hugo Antelo'), findsOneWidget);
    });
  });

  group('operador', () {
    testWidgets('cuenta aprobada: muestra los datos', (t) async {
      await _montar(
        t,
        const MisDatosProveedorPantalla(),
        modo: ModoVisualCampo.oscuro,
        repos: _repos(MisDatosProveedorDemo()),
        tamano: const Size(412, 2400),
      );
      expect(find.text('Rodrigo'), findsOneWidget);
      expect(find.text('Mamani Agroservicios'), findsWidgets);
      expect(find.text('Operador independiente'), findsOneWidget);
      expect(find.text('4587123 SC'), findsOneWidget);
      expect(find.text('2 de octubre de 2026'), findsOneWidget);
      expect(find.text('Titular'), findsOneWidget);
    });

    testWidgets('cuenta sin aprobar: la página abre igual', (t) async {
      await _montar(
        t,
        const MisDatosProveedorPantalla(),
        modo: ModoVisualCampo.oscuro,
        repos: _repos(_ProveedorFalso(() async => _proveedorSinAprobar())),
      );
      expect(find.textContaining('En revisión'), findsOneWidget);
      expect(find.text('Sin registrar'), findsWidgets);
    });

    testWidgets('sin red ofrece reintentar', (t) async {
      await _montar(
        t,
        const MisDatosProveedorPantalla(),
        modo: ModoVisualCampo.oscuro,
        repos: _repos(_ProveedorFalso(() => Future.error(const SinConexion()))),
      );
      expect(find.text('No pudimos cargar tus datos'), findsOneWidget);
      expect(find.text('Reintentar ahora'), findsOneWidget);
    });
  });

  group('goldens', () {
    const tamanos = {
      '360': (Size(360, 640), 1.0),
      '412': (Size(412, 915), 1.0),
      '360_x2': (Size(360, 640), 2.0),
    };
    for (final MapEntry(key: sufijo, value: (tamano, escala))
        in tamanos.entries) {
      testWidgets('mis_datos_cliente_$sufijo', (t) async {
        await _montar(
          t,
          const MisDatosClientePantalla(),
          modo: ModoVisualCampo.claro,
          repos: _repos(MisDatosClienteDemo()),
          tamano: tamano,
          escala: escala,
        );
        if (_conGoldens) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/mis_datos_cliente_$sufijo.png'),
          );
        }
      });
      testWidgets('mis_datos_operador_$sufijo', (t) async {
        await _montar(
          t,
          const MisDatosProveedorPantalla(),
          modo: ModoVisualCampo.oscuro,
          repos: _repos(MisDatosProveedorDemo()),
          tamano: tamano,
          escala: escala,
        );
        if (_conGoldens) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/mis_datos_operador_$sufijo.png'),
          );
        }
      });
    }
  });
}
