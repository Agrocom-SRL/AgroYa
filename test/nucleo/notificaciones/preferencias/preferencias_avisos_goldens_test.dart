// Ajustes → Notificaciones (preferencias de avisos), con el tema del cliente
// y el del operador, a 360 x 640 y 412 x 915 y con el texto a 1,0 y 2,0, con
// la fuente real. Los goldens solo corren en macOS; lo demás en cualquier
// plataforma.

import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/notificaciones/data/preferencias_de_avisos_red.dart';
import 'package:agroya/nucleo/notificaciones/domain/ajustes_de_avisos.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_de_avisos.dart';
import 'package:agroya/nucleo/notificaciones/preferencias/preferencias_avisos_pantalla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';

final bool _conGoldens = Platform.isMacOS;

class _AjustesAndroid implements AjustesDeAvisos {
  @override
  bool get esAndroid => true;
  @override
  Future<void> abrirCanal(String canalAndroid) async {}
  @override
  Future<bool> canalSilenciado(String canalAndroid) async => false;
  @override
  Future<bool> pantallaCompletaPermitida() async => true;
  @override
  Future<void> abrirPantallaCompleta() async {}
}

const _preferencias = PreferenciasDeAvisos(
  general: true,
  categorias: [
    PreferenciaDeCategoria(
      id: 'ofertas_recibidas',
      titulo: 'Ofertas recibidas',
      descripcion: 'Cuando alguien te hace una oferta o una contraoferta.',
      activo: true,
    ),
    PreferenciaDeCategoria(
      id: 'cancelaciones',
      titulo: 'Cancelaciones',
      descripcion: 'Cuando se cancela una solicitud.',
      activo: false,
    ),
    PreferenciaDeCategoria(
      id: 'mensajes',
      titulo: 'Mensajes',
      descripcion: 'Cuando la otra parte te escribe en la conversación.',
      activo: true,
    ),
    PreferenciaDeCategoria(
      id: 'cuenta',
      titulo: 'Cuenta',
      descripcion: 'Aprobación, documentos y restricciones de tu cuenta.',
      activo: true,
      ignoraGeneral: true,
    ),
  ],
);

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
    'cliente_oscuro': AgrocomThemeCampo.construir(
      modo: ModoVisualCampo.oscuro,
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
            'preferencias_avisos_${tema.key}_${tamano.key}_x${escala.toInt()}';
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
              home: PreferenciasAvisosPantalla(
                repositorio: PreferenciasDeAvisosDemo(_preferencias),
                ajustes: _AjustesAndroid(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Recibir notificaciones'), findsOneWidget);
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
