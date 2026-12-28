// Goldens de «Mis cultivos»: la lista y el detalle de un cultivo, en el
// tema claro del flavor cliente, con la fuente real, a 360 de ancho y con el
// texto al 200 %, y los estados cargando y vacío. Regenerar:
//   flutter test --update-goldens test/cliente/cultivos/cultivos_goldens_test.dart
//
// Solo corren en macOS: el render de texto difiere en Linux (CI).

import 'dart:async';
import 'dart:io' show Platform;

import 'package:agroya/cliente/cultivos/presentation/cultivos_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_cultivos.dart';

SolicitudesControladas _repo() => SolicitudesControladas([
  solicitudDe('1', 'Soya', '120', propiedad: 'La Cañada'),
  solicitudDe('2', 'Maíz', '85.5', propiedad: 'El Palmar'),
  solicitudDe('3', 'Soya', '30', propiedad: 'Rincón Norte'),
  solicitudDe('4', '', '10', propiedad: 'Sin sembrar'),
]);

Future<void> _abrir(
  WidgetTester tester,
  SolicitudesControladas repo, {
  double escala = 1,
}) async {
  prepararPantallaCultivos(
    tester,
    tamano: const Size(360, 780),
    escala: escala,
  );
  await tester.pumpWidget(envolverCultivos(repo, const CultivosPantalla()));
  await precargarFotosCultivos(tester);
  await asentarCultivos(tester);
}

Future<void> _comparar(String nombre) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/$nombre.png'),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentesCultivos);

  final saltar = !Platform.isMacOS;

  for (final (sufijo, escala) in [
    ('claro_360', 1.0),
    ('claro_360_texto200', 2.0),
  ]) {
    testWidgets('lista, $sufijo', skip: saltar, (tester) async {
      await _abrir(tester, _repo(), escala: escala);
      await _comparar('cultivos_lista_$sufijo');
    });
  }

  // La cabecera llega a sangre bajo la barra de estado (32 de inset): el
  // verde arranca en y=0 y la flecha y el título quedan debajo de la hora.
  testWidgets('lista bajo la barra de estado', skip: saltar, (tester) async {
    prepararPantallaCultivos(tester, tamano: const Size(360, 780));
    tester.view.padding = const FakeViewPadding(top: 32);
    tester.view.viewPadding = const FakeViewPadding(top: 32);
    await tester.pumpWidget(
      envolverCultivos(_repo(), const CultivosPantalla()),
    );
    await precargarFotosCultivos(tester);
    await asentarCultivos(tester);
    await _comparar('cultivos_lista_barra_estado_claro_360');
  });

  testWidgets('detalle de un cultivo', skip: saltar, (tester) async {
    await _abrir(tester, _repo());
    await tester.tap(find.text('Soya'));
    await asentarCultivos(tester);
    await _comparar('cultivos_detalle_claro_360');
  });

  testWidgets('cargando', skip: saltar, (tester) async {
    final repo = _repo()..cargaPendiente = Completer<void>();
    await _abrir(tester, repo);
    await _comparar('cultivos_cargando_claro_360');
    repo.cargaPendiente!.complete();
    await asentarCultivos(tester);
  });

  testWidgets('vacío', skip: saltar, (tester) async {
    await _abrir(tester, SolicitudesControladas([]));
    await _comparar('cultivos_vacio_claro_360');
  });
}
