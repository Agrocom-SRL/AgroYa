import 'dart:async';

// Cuando el trabajo que el cliente tiene abierto pasa a «finalizada» y el
// servidor deja calificar, la calificación reemplaza al trabajo (no se apilan), una sola vez.
// Si ya calificó, muestra el trabajo terminado sin abrirla.

import 'package:agroya/nucleo/calificar/presentation/calificar_pagina.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_demo.dart';
import 'package:agroya/cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/ui_negociacion_cliente/ayudas.dart';

void main() {
  late BusDeCambios bus;
  setUp(() => bus = BusDeCambios());
  tearDown(() => bus.cerrar());

  Future<DependenciasCliente> abrir(
    WidgetTester tester,
    String id, {
    bool desdeAviso = false,
  }) async {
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
          child: RepositoryProvider<BusDeCambios>.value(
            value: bus,
            child: child!,
          ),
        ),
        home: SolicitudDetallePantalla(
          solicitudId: id,
          ofrecerCalificar: desdeAviso,
        ),
      ),
    );
    await asentar(tester);
    return dependencias;
  }

  Future<void> cambio(
    WidgetTester tester, {
    FuenteDeCambio fuente = FuenteDeCambio.consulta,
  }) async {
    bus.publicarCambio(4102, fuente: fuente);
    await tester.pump(const Duration(seconds: 1));
    await asentar(tester, veces: 8);
  }

  testWidgets('la pantalla abierta pasa a finalizada: la calificación la '
      'reemplaza, una sola vez aunque llegue por socket y por push', (
    tester,
  ) async {
    final dependencias = await abrir(tester, '4102');
    expect(find.byType(CalificarPagina), findsNothing);

    unawaited(
      (dependencias.solicitudes as SolicitudesDemo).terminadaPorElOperador(
        '4102',
      ),
    );
    await asentar(tester);
    await cambio(tester, fuente: FuenteDeCambio.socket);
    await cambio(tester, fuente: FuenteDeCambio.push);
    expect(find.byType(CalificarPagina), findsOneWidget);
    // No se apilan: el trabajo ya no está debajo.
    expect(
      find.byType(SolicitudDetallePantalla, skipOffstage: false),
      findsNothing,
    );

    await cambio(tester);
    expect(find.byType(CalificarPagina), findsOneWidget);
  });

  testWidgets('tocar el aviso de un trabajo terminado y por calificar abre la '
      'calificación', (tester) async {
    await abrir(tester, '4103', desdeAviso: true);
    expect(find.byType(CalificarPagina), findsOneWidget);
    expect(
      find.byType(SolicitudDetallePantalla, skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('sin calificar, «Ver el trabajo» lleva al trabajo terminado con '
      'el reclamo y no vuelve a saltar la calificación', (tester) async {
    await abrir(tester, '4103', desdeAviso: true);
    expect(find.byType(CalificarPagina), findsOneWidget);
    await tester.tap(find.byKey(const Key('calificar-ver-trabajo')));
    await asentar(tester, veces: 8);
    expect(find.byType(CalificarPagina), findsNothing);
    expect(find.byType(SolicitudDetallePantalla), findsOneWidget);
    final entrada = find.text('Reportar un problema');
    await tester.ensureVisible(entrada);
    expect(entrada, findsOneWidget);
  });
}
