// Acerca de DronAgro: marca, versión, documentos legales (misma fuente y
// misma hoja que el registro) y licencias; en las dos apps, claro y oscuro.
//
// Los goldens se regeneran con `flutter test --update-goldens` y solo corren
// en macOS (el render de texto difiere en Linux).

import 'dart:io' show Platform;

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/legal/data/legal_demo.dart';
import 'package:agrocom_field/nucleo/legal/domain/legal.dart';
import 'package:agrocom_field/nucleo/legal/presentation/bloque_legal_registro.dart'
    show abridorDeEnlaces;
import 'package:agrocom_field/nucleo/ui/ajustes/acerca_de_pantalla.dart';
import 'package:agrocom_field/nucleo/ui/ajustes/menu_configuracion_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

class _LegalFalla implements LegalRepositorio {
  _LegalFalla(this.motivo);

  final MotivoFalloLegal motivo;
  int llamadas = 0;

  @override
  Future<VersionesLegales> vigentes() async {
    llamadas++;
    if (llamadas == 1) throw LegalExcepcion(motivo);
    return LegalDemo.vigentesDemo;
  }
}

Future<void> _fuente(String familia, String ruta) async {
  final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
  await cargador.load();
}

Widget _app(
  Widget home, {
  Flavor flavor = Flavor.cliente,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  double escala = 1,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(escala), disableAnimations: true),
    child: child!,
  ),
  home: home,
);

Future<void> _tamano(WidgetTester t, double ancho) async {
  t.view.physicalSize = Size(ancho, 800) * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

void main() {
  // Sin navegador en las pruebas: el documento cae a la hoja con «Copiar».
  abridorDeEnlaces = (_) async => false;
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _fuente('Manrope', 'assets/fonts/Manrope.ttf');
    await _fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  });

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'DronAgro',
      packageName: 'com.agrocom.dronagro.cliente',
      version: '1.4.2',
      buildNumber: '57',
      buildSignature: '',
    );
  });

  testWidgets('muestra la marca, la versión y qué es', (t) async {
    await _tamano(t, 360);
    await t.pumpWidget(
      _app(AcercaDePantalla(legal: LegalDemo()), flavor: Flavor.cliente),
    );
    // Mientras se lee la versión hay esqueleto, no un texto vacío.
    expect(find.byKey(const Key('acerca-version-cargando')), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('Acerca de DronAgro'), findsOneWidget);
    expect(find.text('DronAgro'), findsOneWidget);
    expect(find.text('Cliente'), findsOneWidget);
    expect(find.text('Versión 1.4.2 (build 57)'), findsOneWidget);
    expect(find.textContaining('Agrocom es el titular'), findsOneWidget);
    expect(find.text('© 2026 Agrocom'), findsOneWidget);
    expect(find.textContaining('Agrocom Field'), findsNothing);
  });

  testWidgets('el piloto lleva su distintivo', (t) async {
    await _tamano(t, 360);
    await t.pumpWidget(
      _app(AcercaDePantalla(legal: LegalDemo()), flavor: Flavor.piloto),
    );
    await t.pumpAndSettle();
    expect(find.text('Piloto'), findsOneWidget);
  });

  testWidgets('versión sin build', (t) async {
    PackageInfo.setMockInitialValues(
      appName: 'DronAgro',
      packageName: 'x',
      version: '2.0.0',
      buildNumber: '',
      buildSignature: '',
    );
    await _tamano(t, 360);
    await t.pumpWidget(_app(AcercaDePantalla(legal: LegalDemo())));
    await t.pumpAndSettle();
    expect(find.text('Versión 2.0.0'), findsOneWidget);
  });

  for (final (clave, titulo, url) in [
    (
      'acerca-terminos',
      'Términos y condiciones',
      'https://dronagro.example/terminos',
    ),
    (
      'acerca-privacidad',
      'Política de privacidad',
      'https://dronagro.example/privacidad',
    ),
  ]) {
    testWidgets('«$titulo» abre la hoja con la dirección vigente', (t) async {
      await _tamano(t, 360);
      await t.pumpWidget(_app(AcercaDePantalla(legal: LegalDemo())));
      await t.pumpAndSettle();
      await t.tap(find.byKey(Key(clave)));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('registro-legal-url')), findsOneWidget);
      expect(find.text(url), findsOneWidget);
      expect(find.byKey(const Key('registro-legal-copiar')), findsOneWidget);
    });
  }

  testWidgets('sin red: aviso con qué hacer y Reintentar recupera', (t) async {
    final legal = _LegalFalla(MotivoFalloLegal.sinConexion);
    await _tamano(t, 360);
    await t.pumpWidget(_app(AcercaDePantalla(legal: legal)));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('acerca-legal-fallo')), findsOneWidget);
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    await t.tap(find.byKey(const Key('acerca-terminos')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('registro-legal-url')), findsNothing);
    await t.ensureVisible(find.byKey(const Key('acerca-legal-reintentar')));
    await t.tap(find.byKey(const Key('acerca-legal-reintentar')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('acerca-legal-fallo')), findsNothing);
    await t.tap(find.byKey(const Key('acerca-terminos')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('registro-legal-url')), findsOneWidget);
  });

  testWidgets('error del servidor: aviso distinto del de sin red', (t) async {
    await _tamano(t, 360);
    await t.pumpWidget(
      _app(AcercaDePantalla(legal: _LegalFalla(MotivoFalloLegal.desconocido))),
    );
    await t.pumpAndSettle();
    expect(
      find.textContaining('No pudimos mostrar los documentos legales'),
      findsOne,
    );
  });

  testWidgets('Licencias abre la página de licencias de la app', (t) async {
    await _tamano(t, 360);
    await t.pumpWidget(_app(AcercaDePantalla(legal: LegalDemo())));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('acerca-licencias')));
    await t.tap(find.byKey(const Key('acerca-licencias')));
    await t.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text('DronAgro'), findsWidgets);
  });

  testWidgets('a 200 % de texto no se rompe', (t) async {
    await _tamano(t, 320);
    await t.pumpWidget(
      _app(
        AcercaDePantalla(legal: LegalDemo()),
        escala: 2,
        flavor: Flavor.piloto,
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('el menú ⋮ lleva «Acerca de DronAgro» y navega', (t) async {
    await _tamano(t, 360);
    await t.pumpWidget(
      RepositoryProvider<LegalRepositorio>.value(
        value: LegalDemo(),
        child: _app(
          const Scaffold(body: Center(child: MenuConfiguracionCampo())),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('perfil-menu')));
    await t.pumpAndSettle();
    expect(find.text('Acerca de DronAgro'), findsOneWidget);
    expect(find.text('Acerca de la app'), findsNothing);
    await t.tap(find.byKey(MenuConfiguracionCampo.claves.last));
    await t.pumpAndSettle();
    expect(find.byType(AcercaDePantalla), findsOneWidget);
  });

  group('goldens', () {
    for (final flavor in Flavor.values) {
      for (final modo in ModoVisualCampo.values) {
        for (final ancho in [360.0, 412.0]) {
          final nombre =
              'acerca_de_${flavor.name}_${modo.name}_${ancho.toInt()}';
          testWidgets(nombre, (t) async {
            await _tamano(t, ancho);
            await t.pumpWidget(
              _app(
                AcercaDePantalla(legal: LegalDemo()),
                flavor: flavor,
                modo: modo,
              ),
            );
            await t.pumpAndSettle();
            await expectLater(
              find.byType(AcercaDePantalla),
              matchesGoldenFile('goldens/$nombre.png'),
            );
          }, skip: !Platform.isMacOS);
        }
      }
    }
  });
}
