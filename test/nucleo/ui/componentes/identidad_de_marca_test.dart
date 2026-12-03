// Identidad de cada app: el encabezado de marca («AgroYa» con el distintivo
// «Operador» o «Cliente») y la lista «Qué puedes hacer como …» por flavor.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _envolver(
  Widget child, {
  ModoVisualCampo modo = ModoVisualCampo.oscuro,
}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('es'),
    theme: AgrocomThemeCampo.construir(modo: modo),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  group('EncabezadoDeMarca', () {
    testWidgets('el operador muestra «AgroYa» con el distintivo «Operador»', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(
        _envolver(const EncabezadoDeMarca(rol: RolApp.operador)),
      );
      expect(find.text('AgroYa'), findsOneWidget);
      expect(find.text('Operador'), findsOneWidget);
      expect(find.text('Cliente'), findsNothing);
      expect(find.bySemanticsLabel('AgroYa, app para operadores'), findsOne);
      semantica.dispose();
    });

    testWidgets('el cliente muestra «AgroYa» con el distintivo «Cliente»', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(
        _envolver(
          const EncabezadoDeMarca(rol: RolApp.cliente),
          modo: ModoVisualCampo.claro,
        ),
      );
      expect(find.text('AgroYa'), findsOneWidget);
      expect(find.text('Cliente'), findsOneWidget);
      expect(find.text('Operador'), findsNothing);
      expect(find.bySemanticsLabel('AgroYa, app para clientes'), findsOne);
      semantica.dispose();
    });

    testWidgets('el ícono de cada rol es distinto', (tester) async {
      expect(RolApp.operador.icono, Icons.flight_takeoff_rounded);
      expect(RolApp.cliente.icono, Icons.agriculture_rounded);
      expect(RolApp.cliente.icono, isNot(RolApp.operador.icono));
    });

    testWidgets('compacto y sobre foto no desbordan con texto al 200 %', (
      tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: _envolver(
            const Column(
              children: [
                EncabezadoDeMarca(rol: RolApp.operador, compacto: true),
                EncabezadoDeMarca(rol: RolApp.cliente, sobreFoto: true),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('DistintivoRol', () {
    testWidgets('lleva texto e ícono, no solo color', (tester) async {
      await tester.pumpWidget(
        _envolver(const DistintivoRol(rol: RolApp.operador)),
      );
      expect(find.text('Operador'), findsOneWidget);
      expect(find.byIcon(RolApp.operador.icono), findsOneWidget);
    });
  });

  group('ListaDeCapacidades', () {
    testWidgets('operador: título y cinco capacidades de operador', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envolver(const ListaDeCapacidades(rol: RolApp.operador)),
      );
      expect(find.text('Qué puedes hacer como operador'), findsOneWidget);
      expect(find.text('Qué puedes hacer como cliente'), findsNothing);
      expect(find.textContaining('solicitudes abiertas'), findsOneWidget);
      expect(find.textContaining('precio por hectárea con tu dron'), findsOne);
      expect(find.textContaining('chat'), findsOneWidget);
      expect(find.textContaining('rescinde el contrato'), findsOne);
      expect(find.textContaining('calificaciones que recibes'), findsOne);
    });

    testWidgets('cliente: título y cinco capacidades de cliente', (
      tester,
    ) async {
      await tester.pumpWidget(
        _envolver(
          const ListaDeCapacidades(rol: RolApp.cliente),
          modo: ModoVisualCampo.claro,
        ),
      );
      expect(find.text('Qué puedes hacer como cliente'), findsOneWidget);
      expect(find.text('Qué puedes hacer como operador'), findsNothing);
      expect(find.textContaining('Publica una solicitud'), findsOneWidget);
      expect(find.textContaining('Compara las ofertas'), findsOneWidget);
      expect(find.textContaining('contraoferta o acepta'), findsOneWidget);
      expect(
        find.textContaining('por el chat y consulta tu contrato'),
        findsOneWidget,
      );
      expect(find.textContaining('Califica al operador'), findsOneWidget);
    });

    testWidgets('el título es un encabezado semántico', (tester) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(
        _envolver(const ListaDeCapacidades(rol: RolApp.operador)),
      );
      expect(
        tester.getSemantics(find.text('Qué puedes hacer como operador')),
        matchesSemantics(
          label: 'Qué puedes hacer como operador',
          isHeader: true,
        ),
      );
      semantica.dispose();
    });

    testWidgets('cada rol tiene entre tres y cinco capacidades', (
      tester,
    ) async {
      late AppLocalizations l10n;
      await tester.pumpWidget(
        _envolver(
          Builder(
            builder: (context) {
              l10n = AppLocalizations.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      for (final rol in RolApp.values) {
        expect(capacidadesDeRol(rol, l10n).length, inInclusiveRange(3, 5));
      }
    });
  });
}
