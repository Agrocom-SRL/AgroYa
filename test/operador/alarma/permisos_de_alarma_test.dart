import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/operador/alarma/domain/permisos_de_alarma.dart';
import 'package:agroya/operador/alarma/presentation/aviso_permisos_alarma.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Doble de la plataforma: cada permiso se puede conceder o quitar, y lo que
/// se pidió queda anotado.
class _Plataforma implements PlataformaDeAlarma {
  @override
  bool esAndroid = true;

  EstadoPermiso notif = EstadoPermiso.concedido;
  bool completa = true;
  bool sobre = true;
  bool bateria = true;
  bool silenciado = false;
  bool falla = false;
  final pedidos = <String>[];

  T _o<T>(T v) => falla ? throw Exception('sin plugin') : v;

  @override
  Future<EstadoPermiso> notificaciones() async => _o(notif);
  @override
  Future<EstadoPermiso> pedirNotificaciones() async {
    pedidos.add('notificaciones');
    notif = EstadoPermiso.concedido;
    return notif;
  }

  @override
  Future<bool> pantallaCompleta() async => _o(completa);
  @override
  Future<void> abrirPantallaCompleta() async {
    pedidos.add('pantallaCompleta');
    completa = true;
  }

  @override
  Future<bool> sobreOtrasApps() async => _o(sobre);
  @override
  Future<void> pedirSobreOtrasApps() async {
    pedidos.add('sobreOtrasApps');
    sobre = true;
  }

  @override
  Future<bool> sinOptimizarBateria() async => _o(bateria);
  @override
  Future<void> pedirSinOptimizarBateria() async {
    pedidos.add('bateria');
    bateria = true;
  }

  @override
  Future<bool> canalSilenciado() async => _o(silenciado);
  @override
  Future<void> abrirCanal() async {
    pedidos.add('canal');
    silenciado = false;
  }
}

void main() {
  late _Plataforma p;
  late EvaluadorDePermisosDeAlarma evaluador;

  setUp(() {
    p = _Plataforma();
    evaluador = EvaluadorDePermisosDeAlarma(p);
  });

  group('qué permisos faltan', () {
    test('con todo en orden no falta nada', () async {
      expect(await evaluador.faltantes(), isEmpty);
    });

    test(
      'cada permiso que falta se reporta, en el orden en que se piden',
      () async {
        p
          ..notif = EstadoPermiso.denegado
          ..completa = false
          ..sobre = false
          ..bateria = false
          ..silenciado = true;
        expect(await evaluador.faltantes(), PermisoDeAlarma.values);
      },
    );

    test('cada uno por separado', () async {
      p.notif = EstadoPermiso.denegadoParaSiempre;
      expect(await evaluador.faltantes(), [PermisoDeAlarma.notificaciones]);
      p.notif = EstadoPermiso.concedido;

      p.completa = false;
      expect(await evaluador.faltantes(), [PermisoDeAlarma.pantallaCompleta]);
      p.completa = true;

      p.sobre = false;
      expect(await evaluador.faltantes(), [PermisoDeAlarma.sobreOtrasApps]);
      p.sobre = true;

      p.bateria = false;
      expect(await evaluador.faltantes(), [PermisoDeAlarma.bateria]);
      p.bateria = true;

      p.silenciado = true;
      expect(await evaluador.faltantes(), [PermisoDeAlarma.canalSilenciado]);
    });

    test('un permiso «no requerido» (Android anterior) no falta', () async {
      p.notif = EstadoPermiso.noRequerido;
      expect(await evaluador.faltantes(), isEmpty);
    });

    test('en iOS solo cuentan las notificaciones', () async {
      p
        ..esAndroid = false
        ..completa = false
        ..sobre = false
        ..bateria = false
        ..silenciado = true;
      expect(await evaluador.faltantes(), isEmpty);
      p.notif = EstadoPermiso.denegado;
      expect(await evaluador.faltantes(), [PermisoDeAlarma.notificaciones]);
    });

    test('si el sistema no responde no se muestra ningún aviso', () async {
      p
        ..falla = true
        ..notif = EstadoPermiso.denegado;
      expect(await evaluador.faltantes(), isEmpty);
    });
  });

  group('activar', () {
    test('lleva a cada pantalla y el permiso queda en orden', () async {
      p
        ..notif = EstadoPermiso.denegado
        ..completa = false
        ..sobre = false
        ..bateria = false
        ..silenciado = true;
      for (final permiso in PermisoDeAlarma.values) {
        await evaluador.activar(permiso);
      }
      expect(p.pedidos, [
        'notificaciones',
        'pantallaCompleta',
        'sobreOtrasApps',
        'bateria',
        'canal',
      ]);
      expect(await evaluador.faltantes(), isEmpty);
    });
  });

  group('aviso del Inicio', () {
    Future<void> montar(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ConAvisoDePermisosAlarma(
              evaluador: evaluador,
              child: const Center(child: Text('El mapa')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('con todo en orden no se ve nada', (tester) async {
      await montar(tester);
      expect(find.text('El mapa'), findsOneWidget);
      expect(find.byKey(const Key('permisos-alarma-titulo')), findsNothing);
    });

    testWidgets('si falta algo explica por qué es crucial y ofrece activarlo', (
      tester,
    ) async {
      p.completa = false;
      await montar(tester);
      expect(find.text('El mapa'), findsOneWidget);
      expect(
        find.text('Activa las alarmas para no perder solicitudes'),
        findsOneWidget,
      );
      expect(
        find.textContaining('app cerrada o la pantalla apagada'),
        findsOneWidget,
      );
      expect(find.text('Pantalla completa'), findsOneWidget);
      expect(find.textContaining('más'), findsNothing);
    });

    testWidgets('activar lleva a ajustes y, al quedar todo bien, desaparece', (
      tester,
    ) async {
      p
        ..completa = false
        ..bateria = false;
      await montar(tester);
      // Dos pendientes: un paso a la vez y cuántos faltan.
      expect(find.text('Falta 1 paso más'), findsOneWidget);
      await tester.tap(find.byKey(const Key('permisos-alarma-activar')));
      await tester.pumpAndSettle();
      expect(p.pedidos, ['pantallaCompleta']);
      expect(find.text('Sin ahorro de batería'), findsOneWidget);
      expect(find.textContaining('más'), findsNothing);

      await tester.tap(find.byKey(const Key('permisos-alarma-activar')));
      await tester.pumpAndSettle();
      expect(p.pedidos, ['pantallaCompleta', 'bateria']);
      expect(find.byKey(const Key('permisos-alarma-titulo')), findsNothing);
      expect(find.text('El mapa'), findsOneWidget);
    });

    testWidgets('al volver a primer plano se vuelve a evaluar', (tester) async {
      await montar(tester);
      expect(find.byKey(const Key('permisos-alarma-titulo')), findsNothing);

      // La persona quitó el permiso en los ajustes del teléfono.
      p.sobre = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('permisos-alarma-titulo')), findsOneWidget);
      expect(find.text('Mostrar sobre otras apps'), findsOneWidget);
    });

    testWidgets('con el canal silenciado lo dice y lleva a sus ajustes', (
      tester,
    ) async {
      p.silenciado = true;
      await montar(tester);
      expect(find.text('Sonido de solicitudes nuevas'), findsOneWidget);
      await tester.tap(find.byKey(const Key('permisos-alarma-activar')));
      await tester.pumpAndSettle();
      expect(p.pedidos, ['canal']);
      expect(find.byKey(const Key('permisos-alarma-titulo')), findsNothing);
    });
  });
}
