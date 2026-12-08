// Ayudas compartidas por las pruebas de pantallas que se abren como las abre
// el Perfil (soporte, reclamos, calificar al cliente): fuentes, reloj fijo,
// anfitrión con flecha de volver y asentado sin `pumpAndSettle`. Viven fuera
// de `soporte_pantallas_test.dart` para que quien las usa no dependa de lo
// que esa prueba importa (las secciones del Perfil).

import 'dart:async';
import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/soporte/data/soporte_demo.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../marketplace/dobles_foto.dart';

/// «Ahora» fijo de las pruebas.
final ahoraSoporte = DateTime(2026, 12, 8, 10);

/// El render de texto difiere entre macOS y Linux: los goldens se generan en
/// macOS y en CI (Linux) se omiten.
final bool saltarGoldenSoporte = !Platform.isMacOS;

SoporteDemo soporteDePrueba({
  List<TicketSoporte>? tickets,
  int porPagina = 10,
  String app = 'cliente',
}) => SoporteDemo(
  reloj: () => ahoraSoporte,
  tickets: tickets,
  porPagina: porPagina,
  app: app,
);

Future<void> cargarFuentesSoporte() async {
  Future<void> cargar(String familia, String ruta) async {
    final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
    await cargador.load();
  }

  await cargar('Manrope', 'assets/fonts/Manrope.ttf');
  await cargar('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  await cargar('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
}

/// Abre [pantalla] como la abre el Perfil (sobre una ruta vacía, con flecha
/// de volver), con los repositorios de soporte.
Future<void> abrirSoporte(
  WidgetTester tester,
  Widget pantalla, {
  SoporteRepositorio? soporte,
  LegalRepositorio? legal,
  Flavor flavor = Flavor.cliente,
  Size tamano = const Size(412, 915),
  double escala = 1,
  List<RepositoryProvider<dynamic>> extra = const [],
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
        RepositoryProvider<SoporteRepositorio>.value(
          value: soporte ?? soporteDePrueba(),
        ),
        RepositoryProvider<LegalRepositorio>.value(value: legal ?? LegalDemo()),
        RepositoryProvider<PreparadorFoto>.value(value: preparadorDePrueba()),
        ...extra,
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: flavor,
        ),
        home: _Anfitrion(pantalla),
      ),
    ),
  );
  await asentarSoporte(tester);
}

class _Anfitrion extends StatefulWidget {
  const _Anfitrion(this.pantalla);

  final Widget pantalla;

  @override
  State<_Anfitrion> createState() => _AnfitrionState();
}

class _AnfitrionState extends State<_Anfitrion> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => widget.pantalla)),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

/// Deja pasar cargas sin latencia y transiciones cortas. No usa
/// `pumpAndSettle`: un esqueleto de carga no se detiene solo.
Future<void> asentarSoporte(WidgetTester tester, {int veces = 8}) async {
  for (var i = 0; i < veces; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}
