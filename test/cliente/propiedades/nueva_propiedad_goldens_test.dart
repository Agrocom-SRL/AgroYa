// Goldens de Agregar propiedad (1e) en sus dos pasos, en el tema claro y el
// oscuro del flavor cliente, con la fuente real, a 360 y 412 de ancho y con
// el texto al 200 %, más el paso 2 con lo que falta marcado, completo y con
// el selector de cultivo, y el paso 1 buscando un lugar. Datos demo con
// movimiento reducido. Regenerar:
//   bin/probar flutter test --update-goldens test/cliente/propiedades/nueva_propiedad_goldens_test.dart
//
// Solo corren en macOS: el render de texto difiere en Linux (CI).

import 'dart:io' show Platform;

import 'package:agrocom_field/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agrocom_field/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

const _chico = Size(360, 780);
const _grande = Size(412, 915);

Future<void> _abrir(
  WidgetTester tester, {
  Size tamano = _chico,
  double escala = 1,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  bool datos = false,
}) async {
  prepararPantallaPropiedades(tester, tamano: tamano, escala: escala);
  // El mapa del paso 1 llega a sangre bajo la barra de estado.
  tester.view.padding = const FakeViewPadding(top: 48);
  final repo = PropiedadesControladas();
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SolicitudRepositorio>.value(value: repo.solicitudes),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(modo: modo, flavor: Flavor.cliente),
        home: const NuevaPropiedadPantalla(),
      ),
    ),
  );
  await asentarPropiedades(tester);
  if (datos) await _aDatos(tester);
}

Future<void> _aDatos(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('nueva-propiedad-usar-punto')));
  await asentarPropiedades(tester);
}

Finder _campo(String clave) => find.descendant(
  of: find.byKey(ValueKey(clave)),
  matching: find.byType(TextField),
);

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
    ('oscuro_412', _grande, 1.0, ModoVisualCampo.oscuro),
  ];

  for (final (nombre, tamano, escala, modo) in variantes) {
    testWidgets('paso 1, ubicar la propiedad, $nombre', skip: saltar, (
      tester,
    ) async {
      await _abrir(tester, tamano: tamano, escala: escala, modo: modo);
      await _comparar('nueva_propiedad_paso1_$nombre');
    });

    testWidgets('paso 2, datos de la propiedad, $nombre', skip: saltar, (
      tester,
    ) async {
      await _abrir(
        tester,
        tamano: tamano,
        escala: escala,
        modo: modo,
        datos: true,
      );
      await precargarFotos(tester);
      await _comparar('nueva_propiedad_paso2_$nombre');
    });
  }

  testWidgets('paso 1 buscando un lugar', skip: saltar, (tester) async {
    await _abrir(tester);
    await tester.runAsync(() async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('nueva-propiedad-buscador')),
          matching: find.byType(TextField),
        ),
        'san mat',
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await asentarPropiedades(tester);
    await _comparar('nueva_propiedad_paso1_buscador_claro_360');
  });

  testWidgets('paso 2 con lo que falta marcado', skip: saltar, (tester) async {
    await _abrir(tester, datos: true);
    await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
    await asentarPropiedades(tester);
    await _comparar('nueva_propiedad_paso2_faltantes_claro_360');
  });

  testWidgets('paso 2 completo', skip: saltar, (tester) async {
    await _abrir(tester, datos: true);
    await tester.enterText(_campo('propiedad-nombre'), 'El Palmar');
    await tester.enterText(_campo('propiedad-hectareas'), '420');
    await tester.tap(find.byKey(const ValueKey('propiedad-cultivo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soya').last);
    await tester.pumpAndSettle();
    await precargarFotos(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await asentarPropiedades(tester);
    await _comparar('nueva_propiedad_paso2_completo_claro_360');
  });

  testWidgets('paso 2 eligiendo el cultivo', skip: saltar, (tester) async {
    await _abrir(tester, datos: true);
    await precargarFotos(tester);
    await tester.tap(find.byKey(const ValueKey('propiedad-cultivo')));
    await asentarPropiedades(tester);
    await _comparar('nueva_propiedad_paso2_cultivos_claro_360');
  });
}
