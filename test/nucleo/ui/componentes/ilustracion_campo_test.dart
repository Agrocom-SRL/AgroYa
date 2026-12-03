// `IlustracionEstadoCampo` y su uso en los estados vacío, de error y «no
// encontrado»: se pinta, respeta el ancho y el tope de alto, cae al ícono si
// falta el archivo, no desborda en 360 × 640 al 100 % ni al 200 %, sirve en
// claro y oscuro y queda fuera de la semántica.
//
// Los goldens (macOS) se regeneran con
// `flutter test --update-goldens test/nucleo/ui/componentes/ilustracion_campo_test.dart`.

import 'dart:io';

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/estado_error_marketplace.dart';
import 'package:agrocom_field/nucleo/marketplace/ui/estado_vacio_marketplace.dart';
import 'package:agrocom_field/nucleo/ui/componentes/ilustracion_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

const _chico = Size(360, 640);
const _grande = Size(412, 915);

Future<void> _cargarFuentes() async {
  Future<void> fuente(String familia, String ruta) async {
    final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
    await cargador.load();
  }

  await fuente('Manrope', 'assets/fonts/Manrope.ttf');
  await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
}

Future<void> _montar(
  WidgetTester tester,
  Widget hijo, {
  Size tamano = _chico,
  double escala = 1,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Flavor flavor = Flavor.cliente,
  bool movimientoReducido = true,
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.runAsync(() async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: movimientoReducido,
          ),
          child: child!,
        ),
        home: Scaffold(body: SafeArea(child: hijo)),
      ),
    );
    // El SVG se decodifica de forma asíncrona: hay que dejarlo correr.
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Widget _vacio(IlustracionCampo i) => EstadoVacioMarketplace(
  icono: Icons.inbox_outlined,
  ilustracion: i,
  titulo: 'Todavía no publicaste solicitudes',
  detalle: 'Publica tu lote y compara las ofertas de los operadores.',
  etiquetaAccion: 'Publicar lote',
  alAccion: () {},
);

void main() {
  setUpAll(_cargarFuentes);

  group('IlustracionCampo', () {
    test('cada entrada apunta a un archivo que existe', () {
      for (final i in IlustracionCampo.values) {
        expect(File(i.ruta).existsSync(), isTrue, reason: i.ruta);
      }
    });

    test('la relación de aspecto es la del viewBox', () {
      for (final i in IlustracionCampo.values) {
        final texto = File(i.ruta).readAsStringSync();
        final m = RegExp(r'viewBox="0 0 (\d+) (\d+)"').firstMatch(texto)!;
        expect(
          int.parse(m.group(1)!) / int.parse(m.group(2)!),
          i.relacionAspecto,
          reason: i.ruta,
        );
      }
    });

    test('los textos de 404 y 500 se quitaron', () {
      expect(
        File(IlustracionCampo.noEncontrado.ruta).readAsStringSync(),
        isNot(contains('freepik--error-404')),
      );
      expect(
        File(IlustracionCampo.error.ruta).readAsStringSync(),
        isNot(contains('freepik--Texts')),
      );
    });

    testWidgets('cada archivo se dibuja sin errores', (tester) async {
      for (final i in IlustracionCampo.values) {
        await _montar(
          tester,
          IlustracionEstadoCampo(ilustracion: i, respaldo: const Text('FALLO')),
        );
        expect(find.byType(SvgPicture), findsOneWidget, reason: i.ruta);
        expect(find.text('FALLO'), findsNothing, reason: i.ruta);
        expect(tester.takeException(), isNull, reason: i.ruta);
      }
    });
  });

  group('IlustracionEstadoCampo', () {
    testWidgets('ocupa el ancho de la pantalla con su relación de aspecto', (
      tester,
    ) async {
      await _montar(
        tester,
        const SizedBox(
          width: 360,
          height: 1000,
          child: IlustracionEstadoCampo(
            ilustracion: IlustracionCampo.sinResultados,
            altoDisponible: 2000,
          ),
        ),
      );
      final tam = tester.getSize(find.byType(SvgPicture));
      expect(tam.width, 360);
      expect(tam.height, closeTo(240, 0.01));
    });

    testWidgets('no pasa del ancho máximo y se centra', (tester) async {
      await _montar(
        tester,
        const IlustracionEstadoCampo(
          ilustracion: IlustracionCampo.sinResultados,
          altoDisponible: 3000,
        ),
        tamano: const Size(1000, 1200),
      );
      final caja = tester.getRect(find.byType(SvgPicture));
      expect(caja.width, IlustracionMedidasCampo.anchoMaximo);
      expect(caja.center.dx, closeTo(500, 0.5));
    });

    testWidgets('limita la altura a una fracción del alto disponible', (
      tester,
    ) async {
      await _montar(
        tester,
        const IlustracionEstadoCampo(
          ilustracion: IlustracionCampo.error,
          altoDisponible: 400,
        ),
      );
      final tam = tester.getSize(find.byType(SvgPicture));
      expect(
        tam.height,
        closeTo(400 * IlustracionMedidasCampo.fraccionAlto, 0.01),
      );
      expect(tam.width, tam.height);
    });

    testWidgets('si el archivo falta, pinta el respaldo y no rompe', (
      tester,
    ) async {
      final bundle = _BundleSinSvg();
      await tester.runAsync(() async {
        await tester.pumpWidget(
          DefaultAssetBundle(
            bundle: bundle,
            child: const MaterialApp(
              home: IlustracionEstadoCampo(
                ilustracion: IlustracionCampo.error,
                respaldo: Text('ícono de respaldo'),
              ),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('ícono de respaldo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('queda fuera de la semántica', (tester) async {
      final manejador = tester.ensureSemantics();
      await _montar(
        tester,
        const IlustracionEstadoCampo(ilustracion: IlustracionCampo.sinRed),
      );
      expect(
        find.descendant(
          of: find.byType(IlustracionEstadoCampo),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      expect(
        tester.getSemantics(find.byType(IlustracionEstadoCampo)).label,
        isEmpty,
      );
      manejador.dispose();
    });

    testWidgets('entra con fundido y sin él al reducir el movimiento', (
      tester,
    ) async {
      await _montar(
        tester,
        const IlustracionEstadoCampo(ilustracion: IlustracionCampo.error),
        movimientoReducido: false,
      );
      expect(find.byType(SvgPicture), findsOneWidget);
      await _montar(
        tester,
        const IlustracionEstadoCampo(ilustracion: IlustracionCampo.error),
      );
      final opacidad = tester.widget<Opacity>(find.byType(Opacity).first);
      expect(opacidad.opacity, 1);
    });
  });

  group('Estados con ilustración', () {
    for (final modo in ModoVisualCampo.values) {
      for (final escala in [1.0, 2.0]) {
        testWidgets('vacío, error y no encontrado no desbordan en 360 × 640 '
            '(${modo.name}, texto ×${escala.toInt()})', (tester) async {
          final estados = <Widget>[
            _vacio(IlustracionCampo.vacioSolicitudes),
            EstadoErrorMarketplace(
              titulo: 'No pudimos cargar tus solicitudes',
              detalle: 'Intenta de nuevo en un momento.',
              onReintentar: () {},
            ),
            EstadoErrorMarketplace(
              sinConexion: true,
              titulo: 'Sin conexión',
              detalle: 'Revisa tu señal.',
              onReintentar: () {},
            ),
            EstadoErrorMarketplace(
              ilustracion: IlustracionCampo.noEncontrado,
              titulo: 'No encontramos esta solicitud',
              detalle: 'Vuelve a Solicitudes y ábrela de nuevo.',
              onReintentar: () {},
            ),
          ];
          for (final estado in estados) {
            await _montar(tester, estado, escala: escala, modo: modo);
            expect(tester.takeException(), isNull);
            expect(find.byType(SvgPicture), findsOneWidget);
          }
        });
      }
    }

    testWidgets('sin el archivo, el vacío muestra el ícono de siempre', (
      tester,
    ) async {
      final bundle = _BundleSinSvg();
      await tester.runAsync(() async {
        await tester.pumpWidget(
          DefaultAssetBundle(
            bundle: bundle,
            child: MaterialApp(
              theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
              home: Scaffold(body: _vacio(IlustracionCampo.vacioSolicitudes)),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Goldens', () {
    final conGoldens = Platform.isMacOS;
    final pantallas = <String, (Widget, Flavor)>{
      'vacio_cliente': (
        _vacio(IlustracionCampo.vacioSolicitudes),
        Flavor.cliente,
      ),
      'vacio_operador': (
        EstadoVacioMarketplace(
          icono: Icons.inbox_outlined,
          ilustracion: IlustracionCampo.vacioMisOfertas,
          titulo: 'Todavía no tienes negociaciones',
          detalle: 'Cuando ofertes en el mapa, la conversación aparece aquí.',
          etiquetaAccion: 'Ver lotes en el mapa',
          alAccion: () {},
        ),
        Flavor.operador,
      ),
      'sin_red': (
        EstadoErrorMarketplace(
          sinConexion: true,
          titulo: 'Sin conexión',
          detalle: 'Revisa tu señal e intenta de nuevo.',
          onReintentar: () {},
        ),
        Flavor.cliente,
      ),
      'error': (
        EstadoErrorMarketplace(
          titulo: 'No pudimos cargar tus solicitudes',
          detalle: 'Intenta de nuevo en un momento.',
          onReintentar: () {},
        ),
        Flavor.operador,
      ),
      'no_encontrado': (
        EstadoErrorMarketplace(
          ilustracion: IlustracionCampo.noEncontrado,
          titulo: 'No encontramos esta solicitud',
          detalle: 'Vuelve a Solicitudes y ábrela de nuevo.',
          onReintentar: () {},
        ),
        Flavor.operador,
      ),
    };
    for (final e in pantallas.entries) {
      for (final modo in ModoVisualCampo.values) {
        for (final tam in [_chico, _grande]) {
          testWidgets(
            'golden ${e.key} ${modo.name} ${tam.width.toInt()}x${tam.height.toInt()}',
            (tester) async {
              await _montar(
                tester,
                e.value.$1,
                tamano: tam,
                modo: modo,
                flavor: e.value.$2,
              );
              if (!conGoldens) return;
              await expectLater(
                find.byType(MaterialApp),
                matchesGoldenFile(
                  'goldens/ilustracion_${e.key}_${modo.name}_'
                  '${tam.width.toInt()}x${tam.height.toInt()}.png',
                ),
              );
            },
          );
        }
      }
    }
  });
}

/// Un paquete de recursos al que le faltan las ilustraciones.
class _BundleSinSvg extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key.endsWith('.svg')) throw FlutterError('no está: $key');
    return rootBundle.load(key);
  }
}
