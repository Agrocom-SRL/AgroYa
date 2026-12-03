// El chipTheme del tema: los ChoiceChip y FilterChip de Material con el
// lenguaje de OpcionSeleccionableCampo (compactos, área táctil del flavor,
// elegido en green-100 con borde verde y texto legible).

import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/borde_chip_campo.dart';
import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget hijo, {
  required Flavor flavor,
  required ModoVisualCampo modo,
}) => MaterialApp(
  theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
  home: Scaffold(body: Center(child: hijo)),
);

void main() {
  for (final (flavor, alto) in [
    (Flavor.cliente, ObjetivoTactilCampo.minimo),
    (Flavor.operador, ObjetivoTactilCampo.guantes),
  ]) {
    testWidgets('${flavor.name}: la caja del chip mide $alto y lo visible '
        '8 menos', (tester) async {
      var toques = 0;
      await tester.pumpWidget(
        _app(
          ChoiceChip(
            label: const Text('Cualquiera'),
            selected: false,
            onSelected: (_) => toques++,
          ),
          flavor: flavor,
          modo: ModoVisualCampo.claro,
        ),
      );
      await tester.pumpAndSettle();
      final caja = tester.getRect(find.byType(ChoiceChip));
      expect(caja.height, closeTo(alto, 0.5));
      final tema = Theme.of(tester.element(find.byType(ChoiceChip))).chipTheme;
      final forma = tema.shape! as BordeChipCampo;
      expect(forma.margenVertical, AgrocomThemeCampo.margenChip);
      expect(alto - forma.margenVertical * 2, alto - 8);
      // El margen, fuera de lo visible, también responde.
      await tester.tapAt(Offset(caja.center.dx, caja.top + 1));
      expect(toques, 1);
      // Elegido mide lo mismo: el chip no salta.
      await tester.pumpWidget(
        _app(
          ChoiceChip(
            label: const Text('Cualquiera'),
            selected: true,
            onSelected: (_) {},
          ),
          flavor: flavor,
          modo: ModoVisualCampo.claro,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(ChoiceChip)).height,
        closeTo(caja.height, 0.01),
      );
    });
  }

  testWidgets('elegido: green-100, borde de 1,5 en el acento y texto en su '
      'tono, en los dos temas', (tester) async {
    for (final modo in ModoVisualCampo.values) {
      final tema = AgrocomThemeCampo.construir(
        modo: modo,
        flavor: Flavor.cliente,
      ).chipTheme;
      final paleta = PaletaCampo.deModo(modo, flavor: Flavor.cliente);
      const elegido = {WidgetState.selected};
      const libre = <WidgetState>{};
      expect(tema.color!.resolve(elegido), paleta.acentoContenedor);
      expect(tema.color!.resolve(libre), paleta.superficie);
      final borde = tema.side! as WidgetStateBorderSide;
      expect(borde.resolve(elegido)!.color, paleta.acento);
      expect(borde.resolve(elegido)!.width, AgrocomThemeCampo.bordeChip);
      expect(borde.resolve(libre)!.width, AgrocomThemeCampo.bordeChip);
      final colorTexto = tema.labelStyle!.color! as WidgetStateColor;
      expect(colorTexto.resolve(elegido), paleta.sobreAcentoContenedor);
      expect(tema.checkmarkColor, paleta.sobreAcentoContenedor);
      expect(
        ContrasteWcag.ratio(
          paleta.sobreAcentoContenedor,
          paleta.acentoContenedor,
        ),
        greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
        reason: modo.name,
      );
      expect(
        ContrasteWcag.ratio(colorTexto.resolve(libre), paleta.superficie),
        greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
        reason: modo.name,
      );
    }
  });

  test('la forma se pinta adentro de la caja y conserva el margen al '
      'cambiar el borde', () {
    const forma = BordeChipCampo(radio: 14, margenVertical: 4);
    final ruta = forma.getOuterPath(const Rect.fromLTWH(0, 0, 100, 48));
    final limites = ruta.getBounds();
    expect(limites.top, 4);
    expect(limites.bottom, 44);
    final conBorde = forma.copyWith(side: const BorderSide(width: 2));
    expect(conBorde.margenVertical, 4);
    expect(conBorde.side.width, 2);
  });
}
