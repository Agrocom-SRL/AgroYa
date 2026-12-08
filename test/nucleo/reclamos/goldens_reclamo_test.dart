// Goldens de la pantalla del reclamo de un trabajo, por flavor: el formulario
// para abrirlo, el reclamo con su conversación, el reclamo resuelto con la
// decisión de soporte y el estado sin red. En `cliente` a 360 (también con el
// texto al 200 %) y a 412; en `operador` (modo campo) a 360 y a 412. Un
// desborde falla antes de comparar. Solo macOS (el render de texto difiere en
// Linux).
//
// Se regeneran con
// `flutter test --update-goldens test/nucleo/reclamos/goldens_reclamo_test.dart`.

import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../soporte/soporte_pantallas_test.dart'
    show asentarSoporte, cargarFuentesSoporte, saltarGoldenSoporte;
import 'reclamo_pantalla_test.dart'
    show abrirReclamo, demoDePrueba, reclamoConHilo;

class _Variante {
  const _Variante(this.flavor, this.tamano, this.escala);

  final Flavor flavor;
  final Size tamano;
  final double escala;

  LadoReclamo get lado =>
      flavor == Flavor.cliente ? LadoReclamo.cliente : LadoReclamo.proveedor;

  String get sufijo =>
      '${flavor.name}_claro_${tamano.width.toInt()}x${tamano.height.toInt()}'
      '_x$escala';
}

const _matriz = [
  _Variante(Flavor.cliente, Size(360, 640), 1),
  _Variante(Flavor.cliente, Size(360, 640), 2),
  _Variante(Flavor.cliente, Size(412, 915), 1),
  _Variante(Flavor.operador, Size(360, 640), 1),
  _Variante(Flavor.operador, Size(412, 915), 1),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentesSoporte);

  void matriz(
    String nombre, {
    required Future<void> Function(WidgetTester, _Variante) abrir,
  }) {
    for (final v in _matriz) {
      testWidgets('$nombre · ${v.sufijo}', skip: saltarGoldenSoporte, (
        tester,
      ) async {
        await abrir(tester, v);
        await asentarSoporte(tester, veces: 4);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${nombre}_${v.sufijo}.png'),
        );
      });
    }
  }

  Future<void> abrirCon(
    WidgetTester tester,
    _Variante v,
    ReclamosRepositorio repo,
  ) => abrirReclamo(
    tester,
    repo,
    lado: v.lado,
    flavor: v.flavor,
    tamano: v.tamano,
    escala: v.escala,
  );

  matriz(
    'formulario',
    abrir: (tester, v) => abrirCon(tester, v, demoDePrueba(lado: v.lado)),
  );

  matriz(
    'detalle',
    abrir: (tester, v) => abrirCon(
      tester,
      v,
      demoDePrueba(
        lado: v.lado,
        reclamos: [reclamoConHilo(lado: v.lado)],
      ),
    ),
  );

  matriz(
    'resuelto',
    abrir: (tester, v) async {
      await abrirCon(
        tester,
        v,
        demoDePrueba(
          lado: v.lado,
          reclamos: [
            reclamoConHilo(
              lado: v.lado,
              estado: EstadoReclamo.resuelta,
              conResolucion: true,
            ),
          ],
        ),
      );
      // La decisión queda a la vista.
      await tester.dragUntilVisible(
        find.byKey(const Key('reclamo-resolucion')),
        find.byType(ListView),
        const Offset(0, -120),
      );
    },
  );

  matriz(
    'sin_red',
    abrir: (tester, v) =>
        abrirCon(tester, v, demoDePrueba(lado: v.lado)..sinRed = true),
  );
}
