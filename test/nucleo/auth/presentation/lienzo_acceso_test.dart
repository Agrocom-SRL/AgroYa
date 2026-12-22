// `LienzoAcceso` es el único marco del acceso de las dos apps (ADR 0060,
// fase 1a): solo cambia la marca, que llega por `rol`.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/presentation/lienzo_acceso.dart';
import 'package:agroya/nucleo/auth/presentation/pagina_acceso.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _montar(WidgetTester tester, Widget lienzo) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
      home: lienzo,
    ),
  );
}

void main() {
  for (final rol in RolApp.values) {
    testWidgets('pasa $rol y sus opciones a PaginaAcceso', (tester) async {
      await _montar(
        tester,
        LienzoAcceso(
          rol: rol,
          conVolver: true,
          desplazable: false,
          child: const Text('contenido'),
        ),
      );

      final pagina = tester.widget<PaginaAcceso>(find.byType(PaginaAcceso));
      expect(pagina.rol, rol);
      expect(pagina.conVolver, isTrue);
      expect(pagina.desplazable, isFalse);
      expect(find.text('contenido'), findsOneWidget);
    });
  }

  test('el ancho del formulario es el de PaginaAcceso', () {
    expect(LienzoAcceso.anchoFormulario, PaginaAcceso.anchoFormulario);
  });
}
