// Ayudas de las pruebas de «Rescindir trabajo»: fuentes reales y un montaje
// con el tema de cada flavor (claro en el cliente, modo campo oscuro en el
// operador) a ancho de teléfono pequeño.

import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_demo.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/trabajo/presentation/hoja_rescision.dart';
import 'package:agroya/nucleo/trabajo/presentation/rescision_cubit.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los goldens se generan en macOS; en Linux (CI) el render de texto difiere.
final bool saltarGoldenTrabajo = !Platform.isMacOS;

const telefonoChico = Size(360, 740);

Future<void> cargarFuentesTrabajo() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> cargar(String familia, String ruta) async {
    final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
    await cargador.load();
  }

  await cargar('Manrope', 'assets/fonts/Manrope.ttf');
  await cargar('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  await cargar('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
}

/// Deja pasar cargas y transiciones cortas sin `pumpAndSettle` (un indicador
/// de carga no se detiene solo).
Future<void> asentar(WidgetTester tester, {int veces = 6}) async {
  for (var i = 0; i < veces; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// La hoja «Rescindir trabajo» tal como se ve dentro del modal.
class HojaDePrueba extends StatelessWidget {
  const HojaDePrueba({required this.repo, super.key});

  final TrabajoDemo repo;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => RescisionCubit(repositorio: repo, solicitudId: 16)..cargar(),
    child: const Scaffold(
      body: SafeArea(child: SingleChildScrollView(child: HojaRescision())),
    ),
  );
}

/// Monta la hoja con el tema del [flavor] y el [repo] del trabajo.
Future<void> montarTrabajo(
  WidgetTester tester,
  TrabajoDemo repo, {
  Flavor flavor = Flavor.cliente,
  Size tamano = telefonoChico,
  double escala = 1,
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
    RepositoryProvider<TrabajoRepositorio>.value(
      value: repo,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: flavor == Flavor.cliente
              ? ModoVisualCampo.claro
              : ModoVisualCampo.oscuro,
          flavor: flavor,
        ),
        home: HojaDePrueba(repo: repo),
      ),
    ),
  );
  await asentar(tester);
}
