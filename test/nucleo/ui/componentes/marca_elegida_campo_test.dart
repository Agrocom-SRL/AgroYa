// MarcaElegidaCampo: el disco ámbar de lo elegido (el 10 % de la selección).

import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el ícono sobre el ámbar es AA o más en los tres temas', () {
    final casos = {
      'claro cliente': PaletaCampo.claroCliente,
      'claro operador': PaletaCampo.claroOperador,
      'oscuro': PaletaCampo.oscuro,
    };
    for (final MapEntry(key: nombre, value: paleta) in casos.entries) {
      expect(
        ContrasteWcag.ratio(paleta.sobreAmbar, paleta.ambar),
        greaterThanOrEqualTo(ContrasteWcag.aaTexto),
        reason: nombre,
      );
    }
  });

  testWidgets('pinta el disco ámbar con el check y no se anuncia', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    for (final modo in ModoVisualCampo.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AgrocomThemeCampo.construir(
            modo: modo,
            flavor: Flavor.cliente,
          ),
          home: const Scaffold(body: Center(child: MarcaElegidaCampo())),
        ),
      );
      // El tema anima el cambio de modo: se espera a que termine.
      await tester.pumpAndSettle();
      final paleta = PaletaCampo.deModo(modo, flavor: Flavor.cliente);
      final disco = tester.widget<Container>(
        find.descendant(
          of: find.byType(MarcaElegidaCampo),
          matching: find.byType(Container),
        ),
      );
      expect((disco.decoration! as BoxDecoration).color, paleta.ambar);
      final icono = tester.widget<Icon>(find.byIcon(Icons.check_rounded));
      expect(icono.color, paleta.sobreAmbar);
      expect(
        tester.getSize(find.byType(MarcaElegidaCampo)),
        const Size.square(MarcaElegidaCampo.ladoPorDefecto),
      );
      expect(
        find.descendant(
          of: find.byType(MarcaElegidaCampo),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
    }
    semantica.dispose();
  });
}
