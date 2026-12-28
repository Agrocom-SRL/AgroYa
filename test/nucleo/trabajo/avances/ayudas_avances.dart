// Montaje de «Fotos del avance» con el tema de cada app y las fuentes reales.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/trabajo/domain/avances.dart';
import 'package:agroya/nucleo/trabajo/data/avances_demo.dart';
import 'package:agroya/nucleo/trabajo/presentation/seccion_avances.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../marketplace/dobles_foto.dart';
import '../ayudas_trabajo.dart' show asentar;

/// [cantidad] fotos de ejemplo, la más reciente primero.
List<Avance> fotosDePrueba(int cantidad) => [
  for (var i = cantidad; i > 0; i--)
    Avance(
      id: i,
      url: i.isEven
          ? 'assets/imagenes/fondo_dron_pulverizando.jpg'
          : 'assets/imagenes/fondo_equipo_dron.jpg',
      comentario: i.isEven ? 'Terminamos el lote norte, falta el sur.' : null,
      creadoEn: DateTime(2026, 11, 23, 7, i),
      puedeQuitar: true,
    ),
];

Future<void> montarAvances(
  WidgetTester tester,
  AvancesRepositorio repo, {
  required ParteTrabajo parte,
  bool enMarcha = true,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Size tamano = const Size(360, 740),
  double escala = 1,
  SelectorImagenFalso? selector,
  BusDeCambios? bus,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = escala;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AvancesRepositorio>.value(value: repo),
        RepositoryProvider<PreparadorFoto>.value(
          value: preparadorDePrueba(selector),
        ),
        if (bus != null) RepositoryProvider<BusDeCambios>.value(value: bus),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: modo,
          flavor: parte == ParteTrabajo.cliente
              ? Flavor.cliente
              : Flavor.operador,
        ),
        home: Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                SeccionAvances(
                  solicitudId: 16,
                  parte: parte,
                  enMarcha: enMarcha,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await asentar(tester);
}

/// Toca la pieza de [clave] después de traerla a la vista.
Future<void> tocar(WidgetTester tester, String clave) async {
  final pieza = find.byKey(ValueKey(clave));
  await tester.ensureVisible(pieza);
  await tester.pump();
  await tester.tap(pieza);
  await asentar(tester);
}

/// Decodifica las fotos en pantalla antes de comparar un golden.
Future<void> decodificar(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pump();
}

AvancesDemo repoOperador({int fotos = 2, int maximo = 20}) => AvancesDemo(
  parte: ParteTrabajo.proveedor,
  maximo: maximo,
  fotos: fotosDePrueba(fotos),
);
