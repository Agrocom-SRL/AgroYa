// Los íconos de borrar (basurero) se pintan en el color de peligro de la
// paleta, con contraste AA contra la superficie donde van, en cada modo y
// flavor.

import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<PaletaCampo> _montar(
  WidgetTester tester,
  Widget hijo, {
  required ModoVisualCampo modo,
  required Flavor flavor,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
      home: Scaffold(body: Center(child: hijo)),
    ),
  );
  return tester.element(find.byType(Scaffold)).paleta;
}

Color? _colorIcono(WidgetTester tester, IconData icono) =>
    tester.widget<Icon>(find.byIcon(icono)).color;

void main() {
  for (final modo in ModoVisualCampo.values) {
    for (final flavor in Flavor.values) {
      group('${modo.name} / ${flavor.name}', () {
        testWidgets('IconoBurbujaCampo peligro usa los tokens de error', (
          tester,
        ) async {
          final p = await _montar(
            tester,
            const IconoBurbujaCampo(
              Icons.delete_outline_rounded,
              peligro: true,
            ),
            modo: modo,
            flavor: flavor,
          );
          expect(
            _colorIcono(tester, Icons.delete_outline_rounded),
            p.sobreErrorContenedor,
          );
        });

        testWidgets('FilaAjusteCampo destructiva pinta el basurero en error', (
          tester,
        ) async {
          final p = await _montar(
            tester,
            FilaAjusteCampo(
              icono: Icons.delete_outline_rounded,
              destructiva: true,
              titulo: 'Eliminar',
              alToque: () {},
            ),
            modo: modo,
            flavor: flavor,
          );
          expect(
            _colorIcono(tester, Icons.delete_outline_rounded),
            p.sobreErrorContenedor,
          );
        });

        test('el color de peligro cumple contraste sobre su superficie', () {
          final p = PaletaCampo.deModo(modo, flavor: flavor);
          for (final base in [p.fondo, p.superficie, p.superficieElevada]) {
            expect(
              ContrasteWcag.ratio(p.error, base),
              greaterThanOrEqualTo(ContrasteWcag.aaTexto),
            );
          }
          expect(
            ContrasteWcag.ratio(p.sobreErrorContenedor, p.errorContenedor),
            greaterThanOrEqualTo(ContrasteWcag.aaTexto),
          );
        });
      });
    }
  }
}
