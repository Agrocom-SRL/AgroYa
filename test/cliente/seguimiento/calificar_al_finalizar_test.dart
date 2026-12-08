import 'dart:async';

// Cuando el trabajo que el cliente tiene abierto pasa a «finalizada» y el
// servidor deja calificar, la app abre sola la calificación, una sola vez.
// Si ya calificó, muestra el trabajo terminado sin abrirla.

import 'package:agroya/cliente/calificar/presentation/calificar_pantalla.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/cliente/seguimiento/presentation/seguimiento_pantalla.dart';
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

  Future<DependenciasCliente> abrir(WidgetTester tester, String id) async {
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
        home: SeguimientoPantalla(solicitudId: id, reloj: () => ahoraDePrueba),
      ),
    );
    await asentar(tester);
    return dependencias;
  }

  Future<void> cambio(WidgetTester tester) async {
    bus.publicarCambio(4102, fuente: FuenteDeCambio.consulta);
    await tester.pump(const Duration(seconds: 1));
    await asentar(tester, veces: 8);
  }

  testWidgets('la pantalla abierta pasa a finalizada: abre la calificación '
      'una sola vez', (tester) async {
    final dependencias = await abrir(tester, '4102');
    expect(find.byType(CalificarPantalla), findsNothing);

    unawaited(dependencias.solicitudes.finalizar('4102'));
    await asentar(tester);
    await cambio(tester);
    expect(find.byType(CalificarPantalla), findsOneWidget);

    // «Atrás» deja en el trabajo terminado; otra recarga no la reabre.
    Navigator.of(tester.element(find.byType(CalificarPantalla))).pop();
    await asentar(tester, veces: 8);
    expect(find.byType(CalificarPantalla), findsNothing);
    expect(find.byType(SeguimientoPantalla), findsOneWidget);
    await cambio(tester);
    expect(find.byType(CalificarPantalla), findsNothing);
  });

  testWidgets('tocar el aviso de un trabajo terminado y por calificar abre la '
      'calificación', (tester) async {
    await abrir(tester, '4103');
    expect(find.byType(CalificarPantalla), findsOneWidget);
  });
}
