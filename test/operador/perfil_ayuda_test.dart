// El perfil del operador ofrece el grupo «Ayuda» (ADR 0057), sobre «Privacidad
// y datos», porque su raíz de composición registra `SoporteRepositorio`.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/soporte/data/soporte_demo.dart';
import 'package:agroya/nucleo/soporte/presentation/ayuda_soporte_pantalla.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/perfil/presentation/perfil_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ahora = DateTime(2026, 11, 23, 9);

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final deps = DependenciasProveedor.demo(
      AlmacenDemoProveedor(datos: DatosDemo(reloj: () => ahora)),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(),
        builder: (context, child) => deps.proveer(child: child!),
        home: Scaffold(
          body: PerfilPantalla(reloj: () => ahora, alSalir: () {}),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  test('la demo del operador registra soporte como operador', () {
    final deps = DependenciasProveedor.demo(AlmacenDemoProveedor());
    expect(deps.soporte, isA<SoporteDemo>());
    expect((deps.soporte! as SoporteDemo).app, 'operador');
  });

  testWidgets(
    'el grupo «Ayuda» está sobre «Privacidad y datos» y abre soporte',
    (tester) async {
      await abrir(tester);
      final ayuda = find.byKey(const Key('perfil-ayuda-soporte'));
      final privacidad = find.byKey(const Key('perfil-usuarios-bloqueados'));
      await tester.scrollUntilVisible(
        privacidad,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(ayuda, findsOneWidget);
      expect(
        tester.getTopLeft(ayuda).dy,
        lessThan(tester.getTopLeft(privacidad).dy),
      );
      await tester.ensureVisible(ayuda);
      await tester.tap(ayuda);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(AyudaSoportePantalla), findsOneWidget);
    },
  );
}
