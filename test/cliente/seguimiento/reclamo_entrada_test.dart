// La entrada al reclamo desde el trabajo del cliente: solo un trabajo terminado
// la ofrece y abre la pantalla del reclamo con los motivos del cliente.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/calificar/presentation/calificar_pagina.dart';
import 'package:agroya/cliente/seguimiento/presentation/seguimiento_pantalla.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/reclamos/data/reclamos_demo.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:agroya/nucleo/reclamos/presentation/reclamo_pantalla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/ui_negociacion_cliente/ayudas.dart';

void main() {
  Future<void> abrir(WidgetTester tester, String id) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dependencias = dependenciasDePrueba(almacenDePrueba());
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        builder: (context, child) => dependencias.proveer(
          child: RepositoryProvider<ReclamosRepositorio>.value(
            value: ReclamosDemo(latencia: Duration.zero),
            child: child!,
          ),
        ),
        home: SeguimientoPantalla(solicitudId: id, reloj: () => ahoraDePrueba),
      ),
    );
    await asentar(tester);
    // Un trabajo terminado por calificar abre la calificación en su lugar: la
    // salida al trabajo es «Ver el trabajo».
    if (find.byType(CalificarPagina).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('calificar-ver-trabajo')));
      await asentar(tester, veces: 8);
    }
  }

  testWidgets('un trabajo terminado ofrece «Hacer un reclamo»', (tester) async {
    await abrir(tester, '4103');
    final entrada = find.byKey(const ValueKey('reclamo-entrada'));
    await tester.ensureVisible(entrada);
    expect(find.text('Hacer un reclamo'), findsOneWidget);
    await tester.tap(entrada);
    await asentar(tester, veces: 10);
    expect(find.byType(ReclamoPantalla), findsOneWidget);
    expect(
      find.byKey(const Key('reclamo-motivo-cobertura_incompleta')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('reclamo-motivo-cobro_pendiente')),
      findsNothing,
    );
  });

  testWidgets('un trabajo en marcha no ofrece reclamar', (tester) async {
    await abrir(tester, '4102');
    expect(find.byKey(const ValueKey('reclamo-entrada')), findsNothing);
  });
}
