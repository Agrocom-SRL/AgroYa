// El aviso de permisos de la alarma en la hoja bajo el mapa del operador, en claro y
// oscuro, a 360 x 640 y 412 x 915 y con el texto a 1,0 y 2,0, con la fuente
// real. Los goldens solo corren en macOS; lo demás en cualquier plataforma.

import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/alarma/domain/permisos_de_alarma.dart';
import 'package:agroya/operador/alarma/presentation/aviso_permisos_alarma.dart';

final bool _conGoldens = Platform.isMacOS;

/// Faltan la pantalla completa y la batería.
class _Faltan implements PlataformaDeAlarma {
  @override
  bool get esAndroid => true;
  @override
  Future<EstadoPermiso> notificaciones() async => EstadoPermiso.concedido;
  @override
  Future<EstadoPermiso> pedirNotificaciones() async => EstadoPermiso.concedido;
  @override
  Future<bool> pantallaCompleta() async => false;
  @override
  Future<void> abrirPantallaCompleta() async {}
  @override
  Future<bool> sobreOtrasApps() async => true;
  @override
  Future<void> pedirSobreOtrasApps() async {}
  @override
  Future<bool> sinOptimizarBateria() async => false;
  @override
  Future<void> pedirSinOptimizarBateria() async {}
  @override
  Future<bool> canalSilenciado() async => false;
  @override
  Future<void> abrirCanal() async {}
}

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
    'claro': AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
    'oscuro': AgrocomThemeCampo.construir(modo: ModoVisualCampo.oscuro),
  };
  final tamanos = {
    '360x640': const Size(360, 640),
    '412x915': const Size(412, 915),
  };

  for (final tema in temas.entries) {
    for (final tamano in tamanos.entries) {
      for (final escala in [1.0, 2.0]) {
        final nombre =
            'aviso_permisos_alarma_${tema.key}_${tamano.key}_x${escala.toInt()}';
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
                body: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: AvisoPermisosAlarma(
                        evaluador: EvaluadorDePermisosDeAlarma(_Faltan()),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('permisos-alarma-titulo')),
            findsOneWidget,
          );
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
