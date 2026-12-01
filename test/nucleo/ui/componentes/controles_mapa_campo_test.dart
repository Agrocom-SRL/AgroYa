// Controles flotantes del mapa (patrón Apple Maps): se ven de 44 y se tocan
// en el área del flavor (48 en el cliente, 56 con guantes).

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/controles_mapa_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo, {ModoVisualCampo modo = ModoVisualCampo.claro}) =>
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: modo, flavor: Flavor.cliente),
      home: Scaffold(body: Center(child: hijo)),
    );

void main() {
  group('BotonMapaCampo', () {
    testWidgets('se ve de 44, se toca en 48 y avisa', (tester) async {
      var tocado = 0;
      await tester.pumpWidget(
        _app(
          BotonMapaCampo(
            accion: AccionMapaCampo(
              clave: const ValueKey('boton'),
              icono: Icons.open_in_full_rounded,
              tooltip: 'Ver el mapa en pantalla completa',
              onPressed: () => tocado++,
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(BotonMapaCampo)),
        const Size.square(ObjetivoTactilCampo.minimo),
      );
      expect(
        tester.getSize(find.byType(SuperficieFlotanteCampo)),
        const Size.square(ControlFlotanteCampo.visible),
      );
      expect(
        tester.widget<IconButton>(find.byKey(const ValueKey('boton'))).iconSize,
        ControlFlotanteCampo.icono,
      );
      // Un toque en el borde del área (fuera del círculo dibujado) cuenta.
      final caja = tester.getRect(find.byType(BotonMapaCampo));
      await tester.tapAt(caja.topLeft + const Offset(2, 24));
      expect(tocado, 1);
      expect(find.byTooltip('Ver el mapa en pantalla completa'), findsOne);
    });

    testWidgets('con guantes, el área de toque es de 56', (tester) async {
      await tester.pumpWidget(
        _app(
          BotonMapaCampo(
            areaToque: ObjetivoTactilCampo.guantes,
            accion: AccionMapaCampo(
              icono: Icons.close_rounded,
              tooltip: 'Cerrar el mapa',
              onPressed: () {},
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(BotonMapaCampo)),
        const Size.square(ObjetivoTactilCampo.guantes),
      );
      expect(
        tester.getSize(find.byType(SuperficieFlotanteCampo)),
        const Size.square(ControlFlotanteCampo.visible),
      );
    });
  });

  group('GrupoBotonesMapaCampo', () {
    testWidgets('una cápsula de 44 de ancho con un filo entre acciones', (
      tester,
    ) async {
      final tocadas = <String>[];
      await tester.pumpWidget(
        _app(
          GrupoBotonesMapaCampo(
            acciones: [
              AccionMapaCampo(
                clave: const ValueKey('a'),
                icono: Icons.open_in_full_rounded,
                tooltip: 'Pantalla completa',
                onPressed: () => tocadas.add('a'),
              ),
              AccionMapaCampo(
                clave: const ValueKey('b'),
                icono: Icons.near_me_outlined,
                tooltip: 'Usar mi ubicación',
                onPressed: () => tocadas.add('b'),
              ),
              const AccionMapaCampo(
                clave: ValueKey('c'),
                icono: Icons.add_rounded,
                tooltip: 'Acercar el mapa',
                onPressed: null,
              ),
            ],
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(GrupoBotonesMapaCampo)),
        const Size(48, 48 * 3),
      );
      final capsula = tester.getSize(find.byType(SuperficieFlotanteCampo));
      expect(capsula.width, ControlFlotanteCampo.visible);
      expect(capsula.height, 48 * 3 - 4);
      expect(find.byType(Divider), findsNWidgets(2));
      for (final clave in ['a', 'b', 'c']) {
        expect(
          tester.getSize(find.byKey(ValueKey(clave))),
          const Size.square(48),
        );
      }
      await tester.tap(find.byKey(const ValueKey('b')));
      await tester.tap(find.byKey(const ValueKey('c')));
      expect(tocadas, ['b']);
      expect(
        tester.getSemantics(find.byKey(const ValueKey('c'))),
        isNot(matchesSemantics(isEnabled: true)),
      );
    });

    testWidgets('una sola acción es un botón suelto', (tester) async {
      await tester.pumpWidget(
        _app(
          GrupoBotonesMapaCampo(
            acciones: [
              AccionMapaCampo(
                icono: Icons.close_rounded,
                tooltip: 'Cerrar el mapa',
                onPressed: () {},
              ),
            ],
          ),
        ),
      );
      expect(find.byType(BotonMapaCampo), findsOneWidget);
      expect(find.byType(Divider), findsNothing);
    });
  });

  group('SuperficieFlotanteCampo', () {
    testWidgets('translúcida con desenfoque; en el oscuro, oscura', (
      tester,
    ) async {
      Color? fondo() {
        final cajas = tester.widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(SuperficieFlotanteCampo),
            matching: find.byType(DecoratedBox),
          ),
        );
        return (cajas.last.decoration as ShapeDecoration).color;
      }

      const superficie = SuperficieFlotanteCampo(
        child: SizedBox.square(dimension: 44),
      );
      await tester.pumpWidget(_app(superficie));
      expect(find.byType(BackdropFilter), findsOneWidget);
      final claro = fondo()!;
      expect(claro.a, closeTo(ControlFlotanteCampo.opacidad, 0.01));
      expect(claro.computeLuminance(), greaterThan(0.5));

      await tester.pumpWidget(_app(superficie, modo: ModoVisualCampo.oscuro));
      await tester.pumpAndSettle();
      expect(fondo()!.computeLuminance(), lessThan(0.2));
    });
  });
}
