// Piezas del catálogo que suma la FASE 2 del rediseño del operador:
// `TarjetaFotoEstadoCampo`, `FotoDecorativaCampo`, el `enAcento` de
// `BotonSecundarioCampo` y el `ladoVolver` de `CabeceraVerdeCampo`.

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/cabecera_verde_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/foto_decorativa_campo.dart';
import 'package:agrocom_field/nucleo/ui/componentes/tarjeta_foto_estado_campo.dart';
import 'package:agrocom_field/nucleo/ui/imagenes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> montar(WidgetTester tester, Widget hijo) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
      home: Scaffold(body: ListView(children: [hijo])),
    ),
  );

  group('TarjetaFotoEstadoCampo', () {
    testWidgets('se anuncia como botón con su etiqueta y responde al toque', (
      tester,
    ) async {
      final manejador = tester.ensureSemantics();
      var tocada = 0;
      await montar(
        tester,
        TarjetaFotoEstadoCampo(
          foto: ImagenesCampo.cultivoGenerico,
          titulo: 'Santa Cruz',
          dato: '100 ha',
          estado: const Text('Tu turno'),
          pie: const Text('Vence mañana'),
          onTap: () => tocada++,
        ),
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(TarjetaFotoEstadoCampo)),
        matchesSemantics(
          isButton: true,
          hasTapAction: true,
          label: 'Santa Cruz, 100 ha',
        ),
      );
      await tester.tap(find.text('Santa Cruz'));
      expect(tocada, 1);
      manejador.dispose();
    });

    testWidgets('resaltada lleva borde ámbar de 2; sin toque, sin chevron', (
      tester,
    ) async {
      await montar(
        tester,
        const TarjetaFotoEstadoCampo(
          foto: ImagenesCampo.cultivoGenerico,
          titulo: 'Lote',
          resaltada: true,
        ),
      );
      final contexto = tester.element(find.text('Lote'));
      final forma =
          tester
                  .widget<Material>(
                    find
                        .descendant(
                          of: find.byType(TarjetaFotoEstadoCampo),
                          matching: find.byType(Material),
                        )
                        .first,
                  )
                  .shape!
              as RoundedRectangleBorder;
      expect(forma.side.color, contexto.paleta.ambar);
      expect(forma.side.width, TarjetaFotoEstadoCampo.bordeResaltado);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    });

    testWidgets('con el texto al 200 % no desborda a 360', (tester) async {
      tester.view.physicalSize = const Size(360, 640) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2),
            ),
            child: Scaffold(
              body: ListView(
                children: [
                  TarjetaFotoEstadoCampo(
                    foto: ImagenesCampo.cultivoGenerico,
                    titulo: 'San Ignacio de Velasco',
                    dato: '250 ha · Chiquitania',
                    estado: const Text('Esperando · R3/5'),
                    pie: const Text('Vence jue 26 nov a las 01:00'),
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('FotoDecorativaCampo', () {
    testWidgets('no se anuncia y respeta su alto', (tester) async {
      final manejador = tester.ensureSemantics();
      await montar(
        tester,
        const FotoDecorativaCampo(foto: ImagenesCampo.mandoRc, alto: 120),
      );
      expect(tester.getSize(find.byType(FotoDecorativaCampo)).height, 120);
      expect(
        find.descendant(
          of: find.byType(FotoDecorativaCampo),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      manejador.dispose();
    });
  });

  group('BotonSecundarioCampo.enAcento', () {
    testWidgets('en el operador, el texto y el borde pasan al acento', (
      tester,
    ) async {
      await montar(
        tester,
        Column(
          children: [
            BotonSecundarioCampo(
              key: const ValueKey('neutro'),
              texto: 'Neutro',
              onPressed: () {},
            ),
            BotonSecundarioCampo(
              key: const ValueKey('verde'),
              texto: 'Verde',
              enAcento: true,
              onPressed: () {},
            ),
          ],
        ),
      );
      final paleta = tester.element(find.text('Verde')).paleta;
      ButtonStyle estilo(String clave) => tester
          .widget<OutlinedButton>(
            find.descendant(
              of: find.byKey(ValueKey(clave)),
              matching: find.byType(OutlinedButton),
            ),
          )
          .style!;
      expect(estilo('verde').foregroundColor!.resolve({}), paleta.acentoTexto);
      expect(estilo('verde').side!.resolve({})!.color, paleta.acento);
      expect(estilo('neutro').foregroundColor!.resolve({}), paleta.texto);
      expect(
        tester.getSize(find.byKey(const ValueKey('verde'))).height,
        greaterThanOrEqualTo(56),
      );
    });
  });

  group('CabeceraVerdeCampo.ladoVolver', () {
    testWidgets('el volver mide 48 por defecto y 56 si se pide', (
      tester,
    ) async {
      await montar(tester, CabeceraVerdeCampo(titulo: 'A', alVolver: () {}));
      expect(
        tester.getSize(find.byKey(const ValueKey('cabecera-volver'))).height,
        48,
      );
      await montar(
        tester,
        CabeceraVerdeCampo(titulo: 'A', alVolver: () {}, ladoVolver: 56),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('cabecera-volver'))).height,
        56,
      );
    });
  });
}
