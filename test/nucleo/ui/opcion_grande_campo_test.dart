// OpcionGrandeCampo: la selección grande de la disponibilidad del operador.

import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo, {ModoVisualCampo modo = ModoVisualCampo.claro}) =>
    MaterialApp(
      theme: AgrocomThemeCampo.construir(modo: modo),
      home: Scaffold(body: Center(child: hijo)),
    );

void main() {
  testWidgets('mide 56 o más (guantes), se anuncia y avisa el toque', (
    tester,
  ) async {
    var tocada = 0;
    await tester.pumpWidget(
      _app(
        OpcionGrandeCampo(
          icono: Icons.notifications_active_outlined,
          titulo: 'Disponible',
          detalle: 'Te avisamos de las solicitudes nuevas.',
          seleccionada: false,
          onTap: () => tocada++,
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(OpcionGrandeCampo)).height,
      greaterThanOrEqualTo(OpcionGrandeCampo.altoMinimo),
    );
    expect(
      tester.getSemantics(find.byType(OpcionGrandeCampo)),
      matchesSemantics(
        label: 'Disponible. Te avisamos de las solicitudes nuevas.',
        isButton: true,
        hasSelectedState: true,
        isSelected: false,
        isInMutuallyExclusiveGroup: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.byType(OpcionGrandeCampo));
    expect(tocada, 1);
  });

  testWidgets('elegida: check visible y texto en su tono AAA', (tester) async {
    for (final modo in ModoVisualCampo.values) {
      await tester.pumpWidget(
        _app(
          OpcionGrandeCampo(
            icono: Icons.do_not_disturb_on_outlined,
            titulo: 'Ocupado',
            detalle: 'No te avisamos de solicitudes nuevas.',
            seleccionada: true,
            onTap: () {},
          ),
          modo: modo,
        ),
      );
      await tester.pumpAndSettle();
      final paleta = PaletaCampo.deModo(modo, flavor: Flavor.operador);
      final check = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.byIcon(Icons.check_circle_rounded),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(check.opacity, 1);
      final titulo = tester.widget<Text>(find.text('Ocupado'));
      final detalle = tester.widget<Text>(
        find.text('No te avisamos de solicitudes nuevas.'),
      );
      // La casilla elegida es el ámbar de lo elegido, con el ícono legible.
      final casilla = tester.widget<Icon>(
        find.byIcon(Icons.do_not_disturb_on_outlined),
      );
      expect(casilla.color, paleta.sobreAmbar);
      expect(
        ContrasteWcag.ratio(paleta.sobreAmbar, paleta.ambar),
        greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
        reason: modo.name,
      );
      for (final t in [titulo, detalle]) {
        expect(t.style!.color, paleta.sobreAcentoContenedor);
        expect(
          ContrasteWcag.ratio(t.style!.color!, paleta.acentoContenedor),
          greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
          reason: modo.name,
        );
      }
    }
  });

  testWidgets('sin onTap queda deshabilitada', (tester) async {
    await tester.pumpWidget(
      _app(
        const OpcionGrandeCampo(
          icono: Icons.flight_takeoff_outlined,
          titulo: 'En trabajo',
          seleccionada: false,
          onTap: null,
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byType(OpcionGrandeCampo)),
      matchesSemantics(
        label: 'En trabajo',
        isButton: true,
        hasSelectedState: true,
        isInMutuallyExclusiveGroup: true,
        hasEnabledState: true,
      ),
    );
  });
}
