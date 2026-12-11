// Goldens de «Rescindir trabajo» (ADR 0058) por flavor, a 360 de ancho:
// claro en el cliente y modo campo oscuro en el operador. Escenas: la
// consecuencia del servidor y el error sin conexión. Solo macOS (el render de
// texto difiere en Linux).
//
// Se regeneran con
// `flutter test --update-goldens test/nucleo/trabajo/goldens_trabajo_test.dart`.

import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_demo.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_trabajo.dart';

void main() {
  setUpAll(cargarFuentesTrabajo);

  for (final (flavor, tono) in [
    (Flavor.cliente, 'cliente_claro'),
    (Flavor.operador, 'operador_campo'),
  ]) {
    final parte = flavor == Flavor.cliente
        ? ParteTrabajo.cliente
        : ParteTrabajo.proveedor;

    testWidgets(
      'rescindir consecuencia · $tono · 360',
      skip: saltarGoldenTrabajo,
      (tester) async {
        final repo = TrabajoDemo(parte: parte);
        await montarTrabajo(tester, repo, flavor: flavor);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/rescindir_consecuencia_${tono}_360.png'),
        );
      },
    );

    testWidgets('rescindir sin red · $tono · 360', skip: saltarGoldenTrabajo, (
      tester,
    ) async {
      final repo = TrabajoDemo(parte: parte)..falla = const SinConexion();
      await montarTrabajo(tester, repo, flavor: flavor);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/rescindir_sin_red_${tono}_360.png'),
      );
    });
  }
}
