// «Mis datos» en las dos apps (ADR 0056): abre siempre, filas con ícono y
// sin sección de cuenta, «Eliminar cuenta» al pie, los dos bloques de
// edición, estados de error y sin red, y goldens a 360 y 412 con texto x1 y
// x2.
// La comparación contra el golden solo corre en macOS.

import 'dart:io' show Platform;

import 'package:agroya/cliente/cuenta/data/mis_datos_demo.dart';
import 'package:agroya/cliente/cuenta/domain/mis_datos_repositorio.dart';
import 'package:agroya/cliente/cuenta/presentation/mis_datos_pantalla.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/editar_datos_pantalla.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/data/mapeo_mis_datos_cuenta.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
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
  @override
  Future<void> guardarEmpresa(String? empresa) async {}
}

class _ProveedorFalso implements MisDatosProveedorRepositorio {
  _ProveedorFalso(this._leer);
  final Future<MisDatos> Function() _leer;
  @override
  Future<MisDatos> cargar() => _leer();
  @override
  Future<void> guardarEmpresa(String? empresa) async {}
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
  RepositoryProvider<DatosPersonalesRepositorio>.value(value: _edicion()),
  RepositoryProvider<CuentaSeguridadRepositorio>.value(
    value: CuentaSeguridadDemo(),
  ),
];

DatosPersonalesDemo _edicion({bool puedeEditar = true}) => DatosPersonalesDemo(
  const DatosPersonales(
    nombreCompleto: 'Hugo Antelo Vaca',
    nombres: 'Hugo',
    apellidos: 'Antelo Vaca',
    documento: DocumentoIdentidad(
      tipo: TipoDocumentoIdentidad.ci,
      numero: '4561237 SC',
    ),
    correo: 'hugo.antelo@example.com',
    telefono: '+59177123456',
  ),
  puedeEditar: puedeEditar,
  latencia: Duration.zero,
);

MisDatos _clienteSinAprobar() => mapearMisDatosCuenta({
  'nombre_completo': 'Hugo Antelo',
  'cliente': {'tipo': 'persona'},
});

MisDatos _proveedorSinAprobar() => mapearMisDatosCuenta({
  'nombre_completo': 'Mamani Agroservicios',
  'proveedor': {'tipo': 'independiente', 'razon_social': 'Mamani'},
});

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
    testWidgets('filas con ícono, sin cuenta ni candados, y «Eliminar '
        'cuenta» al pie', (t) async {
      await _montar(
        t,
        MisDatosClientePantalla(alCerrarSesion: () {}),
        modo: ModoVisualCampo.claro,
        repos: _repos(MisDatosClienteDemo()),
        tamano: const Size(412, 2400),
      );
      expect(find.text('Mis datos'), findsOneWidget);
      expect(find.text('Nombre completo'), findsOneWidget);
      expect(find.text('Hugo Antelo Vaca'), findsOneWidget);
      expect(find.text('Cédula de identidad'), findsOneWidget);
      expect(find.text('Celular'), findsOneWidget);
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('hugo.antelo@example.com'), findsOneWidget);
      expect(find.text('Cuenta'), findsNothing);
      expect(find.text('Usuario'), findsNothing);
      expect(find.textContaining('Lo valida'), findsNothing);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
      expect(find.byIcon(Icons.badge_outlined), findsOneWidget);
      expect(find.byKey(const Key('mis-datos-editar')), findsNothing);
      expect(find.text('Editar perfil'), findsNothing);
      expect(
        find.byKey(const Key('mis-datos-eliminar-cuenta')),
        findsOneWidget,
      );
    });

    testWidgets('aprobada: cambiar la cédula pide motivo y queda pendiente', (
      t,
    ) async {
      await _montar(
        t,
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<DatosPersonalesRepositorio>.value(
              value: _edicion(puedeEditar: false),
            ),
          ],
          child: const EditarDatosPantalla(bloque: BloqueDatos.documento),
        ),
        modo: ModoVisualCampo.claro,
        repos: _repos(MisDatosClienteDemo()),
        tamano: const Size(412, 1400),
      );
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const Key('editar-datos-cedula')),
        '7777777 LP',
      );
      await t.pump();
      expect(find.byKey(const Key('editar-datos-motivo')), findsOneWidget);
      await t.enterText(
        find.byKey(const Key('editar-datos-motivo')),
        'Me equivoqué al escribirla',
      );
      await t.tap(find.byKey(const Key('editar-datos-guardar')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('editar-datos-solicitud-enviada')),
        findsOneWidget,
      );
    });

    testWidgets('cuenta sin aprobar: la página abre igual', (t) async {
      await _montar(
        t,
        const MisDatosClientePantalla(),
        modo: ModoVisualCampo.claro,
        repos: _repos(_ClienteFalso(() async => _clienteSinAprobar())),
      );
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

  test('mapeo: empresa editable según edicion.empresa', () {
    final m = mapearMisDatosCuenta({
      'cliente': {'tipo': 'persona', 'empresa': 'Agro Sur'},
      'edicion': {
        'empresa': {'editable': true, 'motivo': null},
      },
    });
    expect(m.empresa?.valor, 'Agro Sur');
    expect(m.empresa?.editable, isTrue);
    expect(
      mapearMisDatosCuenta({
        'cliente': {'tipo': 'persona'},
      }).empresa,
      isNull,
    );
  });

  testWidgets('cliente: la empresa se rotula «Razón social (opcional)»', (
    t,
  ) async {
    await _montar(
      t,
      const MisDatosClientePantalla(),
      modo: ModoVisualCampo.claro,
      repos: _repos(MisDatosClienteDemo()),
      tamano: const Size(412, 2400),
    );
    expect(find.text('Razón social (opcional)'), findsOneWidget);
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
      expect(find.text('Rodrigo Mamani Cruz'), findsOneWidget);
      expect(find.text('Tipo de proveedor'), findsOneWidget);
      expect(find.text('Operador independiente'), findsOneWidget);
      // Independiente: sin rol, empresa ni documento fiscal.
      expect(find.text('Rol'), findsNothing);
      expect(find.text('Empresa'), findsNothing);
      expect(find.text('Documento fiscal'), findsNothing);
    });

    testWidgets('edita la empresa con la etiqueta del operador', (t) async {
      final repo = MisDatosProveedorDemo();
      await _montar(
        t,
        const MisDatosProveedorPantalla(),
        modo: ModoVisualCampo.oscuro,
        repos: _repos(repo),
        tamano: const Size(412, 2400),
      );
      expect(find.text('Empresa (opcional)'), findsOneWidget);
      expect(find.text('Agroservicios del Sur'), findsOneWidget);
      await t.tap(find.byKey(const Key('mis-datos-empresa-referencia')));
      await t.pumpAndSettle();
      await t.enterText(
        find.descendant(
          of: find.byKey(const Key('mis-datos-empresa-campo')),
          matching: find.byType(EditableText),
        ),
        'Drones del Norte',
      );
      await t.tap(find.byKey(const Key('mis-datos-empresa-guardar')));
      await t.pumpAndSettle();
      expect(find.text('Drones del Norte'), findsOneWidget);
    });

    testWidgets('servidor anterior sin edicion.empresa: no se edita', (
      t,
    ) async {
      await _montar(
        t,
        const MisDatosProveedorPantalla(),
        modo: ModoVisualCampo.oscuro,
        repos: _repos(_ProveedorFalso(() async => _proveedorSinAprobar())),
      );
      expect(
        find.byKey(const Key('mis-datos-empresa-referencia')),
        findsNothing,
      );
    });

    testWidgets('cuenta sin aprobar: la página abre igual', (t) async {
      await _montar(
        t,
        const MisDatosProveedorPantalla(),
        modo: ModoVisualCampo.oscuro,
        repos: _repos(_ProveedorFalso(() async => _proveedorSinAprobar())),
      );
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
          MisDatosClientePantalla(alCerrarSesion: () {}),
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
          MisDatosProveedorPantalla(alCerrarSesion: () {}),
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
