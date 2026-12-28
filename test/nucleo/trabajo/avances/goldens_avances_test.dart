// Goldens de «Fotos del avance» (ADR 0066) en claro y oscuro, a 360 y 412, y
// con el texto al 200 %. Solo macOS (el render de texto difiere en Linux).

import 'dart:io';
import 'dart:typed_data';

import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/trabajo/avances/avances_demo.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../marketplace/dobles_foto.dart';
import '../ayudas_trabajo.dart' show cargarFuentesTrabajo, saltarGoldenTrabajo;
import 'ayudas_avances.dart';

/// Elige una foto de verdad, para mirar la vista previa.
class _Galeria extends SelectorImagenFalso {
  @override
  Future<Uint8List?> elegirDeGaleria() async =>
      File('assets/imagenes/fondo_dron_agras_t50.jpg').readAsBytesSync();
}

void main() {
  setUpAll(cargarFuentesTrabajo);

  const vistas = [
    (ModoVisualCampo.claro, Size(360, 740), 1.0),
    (ModoVisualCampo.oscuro, Size(412, 800), 1.0),
    (ModoVisualCampo.claro, Size(360, 1100), 2.0),
  ];

  Future<void> comparar(WidgetTester tester, String nombre) async {
    expect(tester.takeException(), isNull);
    await decodificar(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$nombre.png'),
    );
  }

  for (final (modo, tamano, escala) in vistas) {
    final sufijo = '${modo.name}_${tamano.width.toInt()}_x${escala.toInt()}';

    testWidgets('operador · $sufijo', skip: saltarGoldenTrabajo, (
      tester,
    ) async {
      await montarAvances(
        tester,
        repoOperador(),
        parte: ParteTrabajo.proveedor,
        modo: modo,
        tamano: tamano,
        escala: escala,
      );
      await comparar(tester, 'avances_operador_$sufijo');
    });

    testWidgets('cliente · $sufijo', skip: saltarGoldenTrabajo, (tester) async {
      await montarAvances(
        tester,
        AvancesDemo(fotos: fotosDePrueba(5)),
        parte: ParteTrabajo.cliente,
        modo: modo,
        tamano: tamano,
        escala: escala,
      );
      await comparar(tester, 'avances_cliente_$sufijo');
    });

    testWidgets(
      'nueva foto sin conexión · $sufijo',
      skip: saltarGoldenTrabajo,
      (tester) async {
        final repo = repoOperador();
        await montarAvances(
          tester,
          repo,
          parte: ParteTrabajo.proveedor,
          modo: modo,
          tamano: tamano,
          escala: escala,
          selector: _Galeria(),
        );
        await tocar(tester, 'avances-agregar');
        await tocar(tester, 'avance-foto-galeria');
        repo.falla = const SinConexion();
        await tocar(tester, 'avance-subir');
        await comparar(tester, 'avances_nueva_sin_red_$sufijo');
      },
    );
  }

  testWidgets('cliente sin fotos', skip: saltarGoldenTrabajo, (tester) async {
    await montarAvances(
      tester,
      AvancesDemo(),
      parte: ParteTrabajo.cliente,
      tamano: const Size(360, 320),
    );
    await comparar(tester, 'avances_cliente_vacio');
  });

  testWidgets('operador sin fotos', skip: saltarGoldenTrabajo, (tester) async {
    await montarAvances(
      tester,
      repoOperador(fotos: 0),
      parte: ParteTrabajo.proveedor,
      tamano: const Size(360, 320),
    );
    await comparar(tester, 'avances_operador_vacio');
  });

  testWidgets('operador en el máximo', skip: saltarGoldenTrabajo, (
    tester,
  ) async {
    await montarAvances(
      tester,
      repoOperador(fotos: 3, maximo: 3),
      parte: ParteTrabajo.proveedor,
    );
    await comparar(tester, 'avances_operador_maximo');
  });
}
