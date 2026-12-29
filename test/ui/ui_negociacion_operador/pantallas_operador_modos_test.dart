// Mapa de solicitudes, negociación y mis ofertas del operador en los tres
// modos visuales (claro, oscuro y campo AAA), a ancho de teléfono pequeño
// (360) y grande (412), con la fuente real. Los goldens solo corren en macOS.

import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/mis_ofertas_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/solicitud_abierta_pantalla.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/foto_perfil_repositorio.dart';
import 'package:agroya/nucleo/ui/componentes/insignia_camara_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/l10n/app_localizations.dart';

import 'ayudas.dart';

/// La cuenta sin foto de perfil, confirmado por el servidor.
class _SinFoto implements FotoPerfilRepositorio {
  @override
  Future<String?> actual() async => null;

  @override
  Future<void> quitar() async {}

  @override
  Future<String> subir(List<int> bytes) async => '';
}

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  setUp(() => entorno = EntornoNegociacion());

  Future<void> montarEn(
    WidgetTester tester,
    Widget pantalla,
    ModoVisualCampo modo,
    Size tamano, {
    bool aSangre = false,
  }) async {
    if (aSangre) {
      // Una barra de estado de 24: el inicio pinta el mapa por detrás.
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.resetPadding);
    }
    tester.view.physicalSize = tamano * 2;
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
        theme: AgrocomThemeCampo.construir(modo: modo),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: entorno.dependencias.proveer(child: child!),
        ),
        // El inicio va como en el shell: sin recortar la barra de estado.
        home: Scaffold(body: aSangre ? pantalla : SafeArea(child: pantalla)),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  group('mapa: insignia de cámara', () {
    for (final (modo, tamano, escala) in [
      (ModoVisualCampo.claro, telefonoChico, 1.0),
      (ModoVisualCampo.oscuro, telefonoGrande, 2.0),
    ]) {
      final nombre =
          'insignia_camara_${modo.name}_${tamano.width.toInt()}'
          '_x${escala.toInt()}';
      testWidgets(nombre, (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = escala;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await montarEn(
          tester,
          RepositoryProvider<FotoPerfilRepositorio>.value(
            value: _SinFoto(),
            child: MapaSolicitudesPantalla(reloj: relojFijo),
          ),
          modo,
          tamano,
          aSangre: true,
        );
        expect(find.byType(InsigniaCamaraCampo), findsOneWidget);
        await decodificarImagenes(tester);
        await golden(tester, nombre);
      });
    }
  });

  final pantallas = <String, Widget Function()>{
    'mapa': () => MapaSolicitudesPantalla(reloj: relojFijo),
    'negociacion': () => const NegociacionPantalla(solicitudId: 4),
    'negociacion_primera': () => NegociacionPantalla(
      solicitudId: 1,
      solicitud: entorno.almacenNegociacion.solicitudes.firstWhere(
        (s) => s.id == 1,
      ),
    ),
    'detalle': () => SolicitudAbiertaPantalla(
      reloj: relojFijo,
      solicitud: entorno.almacenNegociacion.solicitudes.firstWhere(
        (s) => s.id == 3,
      ),
    ),
    'mis_ofertas': () => const MisOfertasPantalla(),
  };

  for (final modo in ModoVisualCampo.values) {
    for (final tamano in [telefonoChico, telefonoGrande]) {
      for (final MapEntry(key: nombre, value: pantalla) in pantallas.entries) {
        testWidgets('$nombre en ${modo.name} a ${tamano.width.toInt()}', (
          tester,
        ) async {
          await montarEn(
            tester,
            pantalla(),
            modo,
            tamano,
            aSangre: nombre == 'mapa',
          );
          expect(tester.takeException(), isNull);
          // Mis ofertas y el inicio llevan fotos: se decodifican antes de
          // comparar.
          if (nombre == 'mis_ofertas' || nombre == 'mapa') {
            await decodificarImagenes(tester);
          }
          await golden(
            tester,
            'modos_${nombre}_${modo.name}_${tamano.width.toInt()}',
          );
        });
      }
    }
  }
}
