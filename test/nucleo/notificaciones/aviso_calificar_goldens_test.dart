// El aviso «Trabajo terminado / rescindido, Calificar» de arriba, con el
// tema del cliente (claro) y el del operador (campo), a 360 x 640 y 412 x 915
// y con el texto a 1,0 y 2,0, con la fuente real. Los goldens solo corren en
// macOS; el resto corre en cualquier plataforma.

import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/notificaciones/domain/por_calificar.dart';
import 'package:agroya/nucleo/notificaciones/presentation/aviso_calificar_host.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

final bool _conGoldens = Platform.isMacOS;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Future<void> fuente(String familia, String ruta) async {
      final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
      await cargador.load();
    }

    await fuente('Manrope', 'assets/fonts/Manrope.ttf');
    await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  final temas = {
    'cliente': AgrocomThemeCampo.construir(
      modo: ModoVisualCampo.claro,
      flavor: Flavor.cliente,
    ),
    'operador': AgrocomThemeCampo.construir(),
  };
  final tamanos = {
    '360x640': const Size(360, 640),
    '412x915': const Size(412, 915),
  };

  for (final tema in temas.entries) {
    for (final tamano in tamanos.entries) {
      for (final escala in [1.0, 2.0]) {
        final nombre =
            'aviso_calificar_${tema.key}_${tamano.key}_x${escala.toInt()}';
        testWidgets(nombre, (tester) async {
          tester.view.physicalSize = tamano.value * 2;
          tester.view.devicePixelRatio = 2;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('es'),
              debugShowCheckedModeBanner: false,
              theme: tema.value,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(escala),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: Scaffold(
                body: AvisoCalificarHost(
                  aviso: const PorCalificar(
                    solicitudId: 7,
                    rescindido: false,
                    nombre: 'Lote El Trigal',
                  ),
                  alCalificar: (_) {},
                  alCerrar: () {},
                  duracion: const Duration(hours: 1),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('Trabajo terminado'), findsOneWidget);
          expect(find.byKey(const ValueKey('aviso-calificar')), findsOneWidget);
          expect(tester.takeException(), isNull);
          if (!_conGoldens) return;
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$nombre.png'),
          );
        });
      }
    }
  }
}
