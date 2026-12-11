// Tras publicar, el cliente ve una sola vez la oferta de activar las
// notificaciones del sistema, con su motivo propio (ADR 0026).

import 'package:agroya/cliente/solicitar/domain/pregunta_notificaciones.dart';
import 'package:agroya/cliente/solicitar/presentation/ofrecer_notificaciones.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final motivo = AppLocalizationsEs().permisosNotificacionesMotivoCliente;

  Future<void> publicar(
    WidgetTester tester, {
    GestorPermisosEnMemoria? gestor,
    PreguntaNotificacionesStore? store,
  }) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          if (gestor != null)
            RepositoryProvider<GestorPermisos>.value(value: gestor),
          if (store != null)
            RepositoryProvider<PreguntaNotificacionesStore>.value(value: store),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => ofrecerNotificacionesTrasPublicar(context),
                  child: const Text('publicada'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('publicada'));
    await tester.pumpAndSettle();
  }

  testWidgets('la primera vez explica el motivo del cliente y pide', (
    tester,
  ) async {
    final gestor = GestorPermisosEnMemoria();
    final store = PreguntaNotificacionesMemoria();

    await publicar(tester, gestor: gestor, store: store);

    expect(find.text(motivo), findsOneWidget);
    expect(gestor.pedidos, isEmpty, reason: 'aún no se pregunta al sistema');
    await tester.tap(find.byKey(const Key('permiso-continuar')));
    await tester.pumpAndSettle();
    expect(gestor.pedidos, [PermisoApp.notificaciones]);
    expect(store.preguntada, isTrue);
  });

  testWidgets('después de «Ahora no» no vuelve a insistir', (tester) async {
    final gestor = GestorPermisosEnMemoria();
    final store = PreguntaNotificacionesMemoria();

    await publicar(tester, gestor: gestor, store: store);
    await tester.tap(find.byKey(const Key('permiso-ahora-no')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('publicada'));
    await tester.pumpAndSettle();

    expect(find.text(motivo), findsNothing);
    expect(gestor.pedidos, isEmpty);
  });

  testWidgets('con las notificaciones activas no muestra nada', (tester) async {
    final gestor = GestorPermisosEnMemoria(
      estados: {PermisoApp.notificaciones: EstadoPermiso.concedido},
    );
    final store = PreguntaNotificacionesMemoria();

    await publicar(tester, gestor: gestor, store: store);

    expect(find.text(motivo), findsNothing);
    expect(store.preguntada, isFalse);
  });

  testWidgets('sin la marca en el árbol (demo y pruebas) no hace nada', (
    tester,
  ) async {
    final gestor = GestorPermisosEnMemoria();

    await publicar(tester, gestor: gestor);

    expect(find.text(motivo), findsNothing);
    expect(gestor.pedidos, isEmpty);
  });
}
