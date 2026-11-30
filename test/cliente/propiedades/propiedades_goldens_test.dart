// Goldens de Propiedades (1d, lista y mapa con la hoja a media y completa) y
// Agregar propiedad (1e, también con el mapa a pantalla completa) en el
// tema claro del flavor cliente, con la fuente real, a 360 y 412 de ancho y
// con el texto al 200 %, y los estados cargando, vacío y sin conexión.
// Datos demo con reloj fijo y movimiento reducido. Regenerar:
//   bin/probar flutter test --update-goldens test/cliente/propiedades/propiedades_goldens_test.dart
//
// Solo corren en macOS: el render de texto difiere en Linux (CI).

import 'dart:async';
import 'dart:io' show Platform;

import 'package:agrocom_field/cliente/propiedades/domain/propiedad.dart';
import 'package:agrocom_field/cliente/propiedades/presentation/propiedades_pantalla.dart';
import 'package:agrocom_field/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

const _chico = Size(360, 780);
const _grande = Size(412, 915);

Future<void> _propiedades(
  WidgetTester tester, {
  PropiedadesControladas? repo,
  Size tamano = _chico,
  double escala = 1,
}) async {
  prepararPantallaPropiedades(tester, tamano: tamano, escala: escala);
  await tester.pumpWidget(
    envolverPropiedades(
      repositorio: repo ?? PropiedadesControladas(),
      child: const PropiedadesPantalla(),
    ),
  );
  await precargarFotos(tester);
  await asentarPropiedades(tester);
}

Future<void> _nueva(
  WidgetTester tester, {
  Size tamano = _chico,
  double escala = 1,
}) async {
  prepararPantallaPropiedades(tester, tamano: tamano, escala: escala);
  await tester.pumpWidget(
    envolverPropiedades(
      repositorio: PropiedadesControladas(),
      conScaffold: false,
      child: const NuevaPropiedadPantalla(),
    ),
  );
  await asentarPropiedades(tester);
}

Future<void> _comparar(String nombre) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/$nombre.png'),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentesPropiedades);

  final saltar = !Platform.isMacOS;

  const variantes = [
    ('claro_360', _chico, 1.0),
    ('claro_412', _grande, 1.0),
    ('claro_360_texto200', _chico, 2.0),
  ];

  for (final (nombre, tamano, escala) in variantes) {
    testWidgets('propiedades en lista, $nombre', skip: saltar, (tester) async {
      await _propiedades(tester, tamano: tamano, escala: escala);
      await _comparar('propiedades_lista_$nombre');
    });

    testWidgets('propiedades en el mapa, $nombre', skip: saltar, (
      tester,
    ) async {
      await _propiedades(tester, tamano: tamano, escala: escala);
      final trigo = find.byKey(const ValueKey('propiedad-lote-trigo'));
      await tester.scrollUntilVisible(
        trigo,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      // Entera a la vista: si queda a medias, el toque cae en el pie.
      await tester.ensureVisible(trigo);
      await tester.pump();
      await tester.tap(trigo);
      await asentarPropiedades(tester);
      await _comparar('propiedades_mapa_$nombre');
    });

    testWidgets(
      'propiedades en el mapa con la hoja completa, $nombre',
      skip: saltar,
      (tester) async {
        await _propiedades(tester, tamano: tamano, escala: escala);
        await tester.tap(find.text('Mapa'));
        await asentarPropiedades(tester);
        await tester.tap(find.byKey(const ValueKey('mapa-con-hoja-alternar')));
        await asentarPropiedades(tester);
        await _comparar('propiedades_mapa_completa_$nombre');
      },
    );

    testWidgets('agregar propiedad, $nombre', skip: saltar, (tester) async {
      await _nueva(tester, tamano: tamano, escala: escala);
      await _comparar('nueva_propiedad_$nombre');
    });

    testWidgets(
      'agregar propiedad con el mapa a pantalla completa, $nombre',
      skip: saltar,
      (tester) async {
        await _nueva(tester, tamano: tamano, escala: escala);
        await tester.tap(
          find.byKey(const ValueKey('nueva-propiedad-pantalla-completa')),
        );
        await asentarPropiedades(tester);
        await _comparar('nueva_propiedad_mapa_completo_$nombre');
      },
    );
  }

  testWidgets('propiedades cargando', skip: saltar, (tester) async {
    final repo = PropiedadesControladas()
      ..pendiente = Completer<List<Propiedad>>();
    await _propiedades(tester, repo: repo);
    await _comparar('propiedades_cargando_claro_360');
    repo.pendiente!.complete(const []);
    await asentarPropiedades(tester);
  });

  testWidgets('propiedades vacío', skip: saltar, (tester) async {
    await _propiedades(tester, repo: PropiedadesControladas()..fijas = []);
    await _comparar('propiedades_vacio_claro_360');
  });

  testWidgets('propiedades sin conexión', skip: saltar, (tester) async {
    await _propiedades(
      tester,
      repo: PropiedadesControladas()..falloCarga = const SinConexion(),
    );
    await _comparar('propiedades_sin_conexion_claro_360');
  });

  testWidgets('agregar propiedad completa', skip: saltar, (tester) async {
    await _nueva(tester);
    Finder campo(String clave) => find.descendant(
      of: find.byKey(ValueKey(clave)),
      matching: find.byType(TextField),
    );
    await tester.enterText(campo('propiedad-nombre'), 'El Palmar');
    await tester.enterText(campo('propiedad-hectareas'), '420');
    await tester.tap(find.byKey(const ValueKey('propiedad-cultivo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soya').last);
    await tester.pumpAndSettle();
    await precargarFotos(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await asentarPropiedades(tester);
    await _comparar('nueva_propiedad_completa_claro_360');
  });
  testWidgets('agregar propiedad buscando un lugar', skip: saltar, (
    tester,
  ) async {
    await _nueva(tester);
    final campo = find.descendant(
      of: find.byKey(const ValueKey('nueva-propiedad-buscador')),
      matching: find.byType(TextField),
    );
    await tester.runAsync(() async {
      await tester.enterText(campo, 'san mat');
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await asentarPropiedades(tester);
    await _comparar('nueva_propiedad_buscador_claro_360');
  });

  testWidgets('agregar propiedad eligiendo el cultivo', skip: saltar, (
    tester,
  ) async {
    await _nueva(tester);
    await precargarFotos(tester);
    await tester.tap(find.byKey(const ValueKey('propiedad-cultivo')));
    await asentarPropiedades(tester);
    await _comparar('nueva_propiedad_cultivos_claro_360');
  });
}
