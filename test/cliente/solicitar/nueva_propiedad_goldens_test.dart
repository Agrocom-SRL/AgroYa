import 'dart:io' show Platform;

import 'package:agrocom_field/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_solicitar.dart';

void main() {
  setUpAll(cargarFuentes);

  for (final (nombre, tamano) in [
    ('360', const Size(360, 780)),
    ('412', const Size(412, 915)),
  ]) {
    testWidgets('nueva propiedad · claro $nombre', (tester) async {
      prepararPantalla(tester, tamano);
      await tester.pumpWidget(
        envolver(
          repositorio: RepositorioEspia(),
          conScaffold: false,
          child: const NuevaPropiedadPantalla(),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(NuevaPropiedadPantalla),
        matchesGoldenFile('goldens/nueva_propiedad_claro_$nombre.png'),
      );
    }, skip: !Platform.isMacOS);
  }
}
