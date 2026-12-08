// La alarma de solicitudes nuevas del operador, en el claro y el oscuro de
// campo, a 360 x 640 y 412 x 915, con la fuente real. Los goldens solo corren
// en macOS; el resto de las comprobaciones corre en cualquier plataforma.

import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/alarma_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final bool _conGoldens = Platform.isMacOS;

const _chico = Size(360, 640);
const _grande = Size(412, 915);

SolicitudAbierta _solicitud(int id, {bool urgente = true}) => SolicitudAbierta(
  id: id,
  hectareas: Decimal.parse('120'),
  precioHaPropuesto: Decimal.parse('85'),
  ofertasVigentes: 0,
  lugar: 'Ñuflo de Chávez, Santa Cruz',
  cultivo: 'Soya',
  urgente: urgente,
  ventanaDesde: DateTime(2026, 12, 15),
  ventanaHasta: DateTime(2026, 12, 20),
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

  Future<void> montar(
    WidgetTester tester,
    AlertaVivo alerta, {
    required ModoVisualCampo modo,
    Size tamano = _grande,
    double escala = 1.0,
    ValueChanged<RespuestaAlarma>? alResponder,
  }) async {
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
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: AlarmaPantalla(
          alerta: alerta,
          alResponder: alResponder ?? (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> golden(WidgetTester tester, String nombre) async {
    if (!_conGoldens) return;
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$nombre.png'),
    );
  }

  final modos = {
    'claro': ModoVisualCampo.claro,
    'oscuro': ModoVisualCampo.oscuro,
  };
  final tamanos = {'360x640': _chico, '412x915': _grande};

  for (final modo in modos.entries) {
    for (final tamano in tamanos.entries) {
      testWidgets('una solicitud urgente, ${modo.key} a ${tamano.key}', (
        tester,
      ) async {
        await montar(
          tester,
          AlertaSolicitudes([_solicitud(1)]),
          modo: modo.value,
          tamano: tamano.value,
        );
        expect(find.text('Nueva solicitud'), findsOneWidget);
        expect(find.text('Urgente'), findsOneWidget);
        expect(find.text('120 ha'), findsOneWidget);
        expect(find.text('Soya'), findsOneWidget);
        expect(find.text('Ñuflo de Chávez, Santa Cruz'), findsOneWidget);
        expect(find.text('Ver solicitud'), findsOneWidget);
        expect(find.text('Ahora no'), findsOneWidget);
        await golden(tester, 'alarma_${modo.key}_${tamano.key}_x2');
      });
    }
  }

  testWidgets('varias solicitudes dicen cuántas y llevan a la lista', (
    tester,
  ) async {
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1), _solicitud(2, urgente: false)]),
      modo: ModoVisualCampo.claro,
      tamano: _chico,
    );
    expect(find.text('2 solicitudes nuevas'), findsOneWidget);
    expect(find.text('Ver solicitudes'), findsOneWidget);
    await golden(tester, 'alarma_varias_claro_360x640_x2');
  });

  testWidgets('sin la urgencia del servidor no hay insignia', (tester) async {
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1, urgente: false)]),
      modo: ModoVisualCampo.claro,
    );
    expect(find.text('Urgente'), findsNothing);
  });

  testWidgets('los botones miden al menos 56 y responden', (tester) async {
    final respuestas = <RespuestaAlarma>[];
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1)]),
      modo: ModoVisualCampo.oscuro,
      alResponder: respuestas.add,
    );
    expect(
      tester.getSize(find.byType(BotonPrimarioCampo)).height,
      greaterThanOrEqualTo(56),
    );
    expect(
      tester.getSize(find.byType(BotonSecundarioCampo)).height,
      greaterThanOrEqualTo(56),
    );
    await tester.tap(find.text('Ver solicitud'));
    await tester.tap(find.text('Ahora no'));
    expect(respuestas, [RespuestaAlarma.ver, RespuestaAlarma.ahoraNo]);
  });

  testWidgets('con el texto al 200 % no desborda a 360 de ancho', (
    tester,
  ) async {
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1)]),
      modo: ModoVisualCampo.claro,
      tamano: _chico,
      escala: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Ver solicitud'), findsOneWidget);
  });

  testWidgets('la alarma se anuncia a los lectores de pantalla', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await montar(
      tester,
      AlertaSolicitudes([_solicitud(1)]),
      modo: ModoVisualCampo.claro,
    );
    expect(
      find.bySemanticsLabel('Alarma de solicitudes nuevas'),
      findsOneWidget,
    );
    semantica.dispose();
  });
}
