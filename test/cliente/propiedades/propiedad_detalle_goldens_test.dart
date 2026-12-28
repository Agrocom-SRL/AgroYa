// Goldens de la vista de una propiedad (cliente), con la fuente real: claro a
// 360 y 412 de ancho y con el texto al 200 %, oscuro, y los estados cargando,
// sin fotos y sin conexión. Regenerar:
//   flutter test --update-goldens test/cliente/propiedades/propiedad_detalle_goldens_test.dart
//
// Solo corren en macOS: el render de texto difiere en Linux (CI).

import 'dart:async';
import 'dart:io' show Platform;

import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/propiedades/presentation/propiedad_detalle_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

const _chico = Size(360, 780);
const _grande = Size(412, 915);

Propiedad _propiedad({bool conFotos = true}) => Propiedad(
  lote: Lote(
    id: '7',
    nombre: 'El Palmar',
    ubicacion: 'Cuatro Cañadas',
    cultivo: 'Soya',
    hectareas: Decimal.parse('120'),
    poligono: const [GeoPunto(-17.2, -62.65)],
    fotos: conFotos
        ? const [
            FotoTerreno(
              id: 1,
              url: 'assets/imagenes/fondo_dron_pulverizando.jpg',
            ),
            FotoTerreno(
              id: 2,
              url: 'assets/imagenes/fondo_dron_sobre_agua.jpg',
            ),
            FotoTerreno(
              id: 3,
              url: 'assets/imagenes/fondo_dron_pulverizando.jpg',
            ),
            FotoTerreno(
              id: 4,
              url: 'assets/imagenes/fondo_dron_sobre_agua.jpg',
            ),
            FotoTerreno(
              id: 5,
              url: 'assets/imagenes/fondo_dron_pulverizando.jpg',
            ),
            FotoTerreno(
              id: 6,
              url: 'assets/imagenes/fondo_dron_sobre_agua.jpg',
            ),
          ]
        : const [],
  ),
  accesos: 'Tranca azul, segundo camino a la derecha',
);

Future<void> _pantalla(
  WidgetTester tester,
  PropiedadesControladas repo, {
  Size tamano = _chico,
  double escala = 1,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  bool recienRegistrada = false,
}) async {
  prepararPantallaPropiedades(tester, tamano: tamano, escala: escala);
  tester.view.padding = const FakeViewPadding(top: 48);
  await tester.pumpWidget(
    envolverPropiedades(
      repositorio: repo,
      conScaffold: false,
      modo: modo,
      child: PropiedadDetallePantalla(
        propiedadId: '7',
        alPublicar: (_) {},
        recienRegistrada: recienRegistrada,
      ),
    ),
  );
  await tester.runAsync(() async {
    final contexto = tester.element(find.byType(MaterialApp));
    for (final f in const [
      'assets/imagenes/fondo_dron_pulverizando.jpg',
      'assets/imagenes/fondo_dron_sobre_agua.jpg',
    ]) {
      await precacheImage(AssetImage(f), contexto);
    }
  });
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
    ('claro_360', _chico, 1.0, ModoVisualCampo.claro),
    ('claro_412', _grande, 1.0, ModoVisualCampo.claro),
    ('claro_360_texto200', _chico, 2.0, ModoVisualCampo.claro),
    ('oscuro_360', _chico, 1.0, ModoVisualCampo.oscuro),
  ];

  for (final (nombre, tamano, escala, modo) in variantes) {
    testWidgets('detalle de propiedad $nombre', (tester) async {
      await _pantalla(
        tester,
        PropiedadesControladas()..fijas = [_propiedad()],
        tamano: tamano,
        escala: escala,
        modo: modo,
      );
      await _comparar('propiedad_detalle_$nombre');
    }, skip: saltar);
  }

  for (final (nombre, tamano, escala, modo) in variantes) {
    for (final conFotos in [true, false]) {
      final que = conFotos ? 'fotos' : 'sin_fotos';
      testWidgets('$que a la vista $nombre', (tester) async {
        await _pantalla(
          tester,
          PropiedadesControladas()..fijas = [_propiedad(conFotos: conFotos)],
          tamano: tamano,
          escala: escala,
          modo: modo,
        );
        for (var i = 0; i < 4; i++) {
          await tester.drag(
            find.byKey(const ValueKey('propiedad-detalle-desplazable')),
            const Offset(0, -600),
          );
          await tester.pump();
        }
        await asentarPropiedades(tester);
        await _comparar('propiedad_detalle_${que}_$nombre');
      }, skip: saltar);
    }
  }

  for (final (nombre, tamano, escala, modo) in variantes) {
    testWidgets('recién registrada $nombre', (tester) async {
      await _pantalla(
        tester,
        PropiedadesControladas()..fijas = [_propiedad(conFotos: false)],
        tamano: tamano,
        escala: escala,
        modo: modo,
        recienRegistrada: true,
      );
      await _comparar('propiedad_detalle_recien_registrada_$nombre');
    }, skip: saltar);
  }

  testWidgets('confirmar que se quita una foto (claro 360)', (tester) async {
    await _pantalla(tester, PropiedadesControladas()..fijas = [_propiedad()]);
    final quitar = find.byKey(const Key('fotos-terreno-quitar-1'));
    await tester.scrollUntilVisible(
      quitar,
      300,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('propiedad-detalle-desplazable')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(quitar);
    await tester.pumpAndSettle();
    await tester.tap(quitar);
    await asentarPropiedades(tester);
    await _comparar('propiedad_detalle_quitar_foto_claro_360');
  }, skip: saltar);

  testWidgets('cargando (claro 360)', (tester) async {
    final repo = PropiedadesControladas()
      ..propiedadPendiente = Completer<Propiedad>();
    await _pantalla(tester, repo);
    await _comparar('propiedad_detalle_cargando_claro_360');
  }, skip: saltar);

  testWidgets('sin conexión (claro 360)', (tester) async {
    final repo = PropiedadesControladas()..falloPropiedad = const SinConexion();
    await _pantalla(tester, repo);
    await _comparar('propiedad_detalle_sin_red_claro_360');
  }, skip: saltar);
}
