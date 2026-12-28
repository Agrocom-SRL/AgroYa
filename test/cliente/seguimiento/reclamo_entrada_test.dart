// Cómo pide ayuda el cliente desde el detalle: en marcha, un ticket del trabajo
// (el servidor todavía no admite un reclamo); terminado, el reclamo; con uno
// abierto, su estado.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/cliente/problema/presentation/reportar_problema_pantalla.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart';
import 'package:agroya/nucleo/soporte/data/soporte_demo.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/soporte/presentation/nuevo_ticket_pantalla.dart';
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
  Future<void> abrir(
    WidgetTester tester,
    String id, {
    EstadoSolicitud? estado,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final almacen = almacenDePrueba();
    if (estado != null) {
      almacen.reemplazar(almacen.porId(id)!.copiarCon(estado: estado));
    }
    final dependencias = dependenciasDePrueba(almacen);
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
            child: RepositoryProvider<SoporteRepositorio>.value(
              value: SoporteDemo(),
              child: child!,
            ),
          ),
        ),
        home: SolicitudDetallePantalla(solicitudId: id),
      ),
    );
    await asentar(tester);
  }

  Future<void> tocar(WidgetTester tester, Finder boton) async {
    await tester.ensureVisible(boton);
    await asentar(tester);
    await tester.tap(boton);
    await asentar(tester, veces: 10);
  }

  testWidgets('en marcha, «Reportar un problema» abre un ticket del trabajo', (
    tester,
  ) async {
    await abrir(tester, '4102');
    expect(find.byKey(const ValueKey('reclamo-entrada')), findsNothing);
    await tocar(tester, find.text('Reportar un problema'));
    final ticket = tester.widget<NuevoTicketPantalla>(
      find.byType(NuevoTicketPantalla),
    );
    expect(ticket.solicitudId, 4102);
  });

  testWidgets('terminado, «Reportar un problema» abre el reclamo', (
    tester,
  ) async {
    await abrir(tester, '4103');
    await tocar(tester, find.text('Reportar un problema'));
    expect(find.byType(ReportarProblemaPantalla), findsOneWidget);
  });

  testWidgets('con un reclamo abierto, «Ver mi reclamo» lleva a él', (
    tester,
  ) async {
    await abrir(tester, '4103', estado: EstadoSolicitud.enReclamo);
    expect(find.text('Ver mi reclamo'), findsOneWidget);
    await tocar(tester, find.byKey(const ValueKey('reclamo-entrada')));
    expect(find.byType(ReclamoPantalla), findsOneWidget);
  });
}
