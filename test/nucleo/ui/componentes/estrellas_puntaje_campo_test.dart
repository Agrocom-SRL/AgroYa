import 'package:agrocom_field/nucleo/ui/colores_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/estrellas_puntaje_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder _estrellas(String tipo) => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('estrella-$tipo-'),
);

Widget _en(ModoVisualCampo modo, int valor) => MaterialApp(
  theme: AgrocomThemeCampo.construir(modo: modo),
  home: Scaffold(
    body: EstrellasPuntajeCampo(
      valor: valor,
      etiqueta: 'Calificaste con $valor de 5 estrellas',
    ),
  ),
);

void main() {
  for (final n in [1, 3, 5]) {
    testWidgets('$n llenas y ${5 - n} vacías, sin texto visible', (
      tester,
    ) async {
      await tester.pumpWidget(_en(ModoVisualCampo.claro, n));
      expect(_estrellas('llena'), findsNWidgets(n));
      expect(_estrellas('vacia'), findsNWidgets(5 - n));
      expect(find.byType(Text), findsNothing);
      expect(
        find.bySemanticsLabel('Calificaste con $n de 5 estrellas'),
        findsOneWidget,
      );
    });
  }

  testWidgets('las llenas son doradas con contraste y las vacías grises', (
    tester,
  ) async {
    await tester.pumpWidget(_en(ModoVisualCampo.claro, 4));
    final llena = tester.widget<Icon>(_estrellas('llena').first);
    final vacia = tester.widget<Icon>(_estrellas('vacia'));
    expect(llena.icon, Icons.star_rounded);
    expect(llena.color, ColoresCampo.estrellaOperador);
    // Ícono sobre la tarjeta blanca: al menos 3:1 (WCAG 1.4.11).
    final l = llena.color!.computeLuminance();
    expect((1.05) / (l + 0.05), greaterThanOrEqualTo(3));
    expect(vacia.icon, Icons.star_outline_rounded);
    expect(
      vacia.color,
      PaletaCampo.deModo(ModoVisualCampo.claro).textoSecundario,
    );
  });
}
