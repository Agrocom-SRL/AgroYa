import 'dart:async';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/notificaciones/data/preferencias_de_avisos_red.dart';
import 'package:agroya/nucleo/notificaciones/domain/ajustes_de_avisos.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_de_avisos.dart';
import 'package:agroya/nucleo/notificaciones/preferencias/preferencias_avisos_cubit.dart';
import 'package:agroya/nucleo/notificaciones/preferencias/preferencias_avisos_pantalla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _inicial = PreferenciasDeAvisos(
  general: true,
  categorias: [
    PreferenciaDeCategoria(
      id: 'cancelaciones',
      titulo: 'Cancelaciones',
      descripcion: 'Cuando se cancela una solicitud',
      activo: true,
    ),
    PreferenciaDeCategoria(
      id: 'mensajes',
      titulo: 'Mensajes',
      descripcion: 'Cuando te escriben',
      activo: true,
    ),
    PreferenciaDeCategoria(
      id: 'cuenta',
      titulo: 'Cuenta',
      descripcion: 'Aprobación y documentos',
      activo: true,
      ignoraGeneral: true,
    ),
  ],
);

/// Un repositorio que se puede hacer fallar o demorar.
class _Repo implements PreferenciasDeAvisosRepositorio {
  PreferenciasDeAvisos valor = _inicial;
  bool falla = false;
  Object? error;
  bool fallaAlLeer = false;
  Completer<void>? espera;
  final guardados =
      <
        ({
          bool? general,
          SilencioDeAvisos? silencio,
          Map<String, bool>? categorias,
        })
      >[];

  @override
  Future<PreferenciasDeAvisos> leer() async {
    if (fallaAlLeer) throw Exception('sin red');
    return valor;
  }

  @override
  Future<PreferenciasDeAvisos> guardar({
    bool? general,
    SilencioDeAvisos? silencio,
    Map<String, bool>? categorias,
  }) async {
    guardados.add((
      general: general,
      silencio: silencio,
      categorias: categorias,
    ));
    await espera?.future;
    if (error != null) throw error!;
    if (falla) throw Exception('rechazado');
    var v = valor;
    if (general != null) v = v.conGeneral(general);
    if (silencio != null) v = v.conSilencio(silencio);
    categorias?.forEach((id, a) => v = v.conCategoria(id, activo: a));
    return valor = v;
  }
}

class _Ajustes implements AjustesDeAvisos {
  _Ajustes({this.android = true});
  final bool android;
  final abiertos = <String>[];

  @override
  bool get esAndroid => android;
  @override
  Future<void> abrirCanal(String canalAndroid) async =>
      abiertos.add(canalAndroid);
  @override
  Future<bool> canalSilenciado(String canalAndroid) async => false;
  @override
  Future<bool> pantallaCompletaPermitida() async => true;
  @override
  Future<void> abrirPantallaCompleta() async {}
}

void main() {
  group('lectura del contrato', () {
    test('lee general, categorías y si ignoran el general', () {
      final p = PreferenciasDeAvisos.deJson({
        'general': false,
        'categorias': [
          {
            'id': 'mensajes',
            'titulo': 'Mensajes',
            'descripcion': 'Chat',
            'activo': false,
            'ignora_general': false,
          },
          {
            'id': 'cuenta',
            'titulo': 'Cuenta',
            'descripcion': 'Cuenta',
            'activo': true,
            'ignora_general': true,
          },
          {'sin_id': true},
        ],
      });
      expect(p.general, isFalse);
      expect(p.categorias.map((c) => c.id), ['mensajes', 'cuenta']);
      expect(p.categorias.first.activo, isFalse);
      expect(p.categorias.last.ignoraGeneral, isTrue);
    });

    test('lee el silencio con su zona y lo da por apagado si falta', () {
      final p = PreferenciasDeAvisos.deJson({
        'general': true,
        'silencio': {
          'activo': true,
          'desde': '21:00',
          'hasta': '05:30',
          'zona': 'America/La_Paz',
        },
        'categorias': <Object>[],
      });
      expect(
        p.silencio,
        const SilencioDeAvisos(
          activo: true,
          desde: '21:00',
          hasta: '05:30',
          zona: 'America/La_Paz',
        ),
      );
      final sin = PreferenciasDeAvisos.deJson({'categorias': <Object>[]});
      expect(sin.silencio, const SilencioDeAvisos());
      expect(sin.silencio.activo, isFalse);
    });

    test('la red hace GET y PUT parcial a /api/preferencias/avisos', () async {
      final puts = <(String, Object?)>[];
      final repo = PreferenciasDeAvisosRed(
        obtener: (ruta) async => {'general': true, 'categorias': <Object>[]},
        guardar: (ruta, {datos}) async {
          puts.add((ruta, datos));
          return {'general': false, 'categorias': <Object>[]};
        },
      );
      expect((await repo.leer()).general, isTrue);
      final guardada = await repo.guardar(general: false);
      expect(guardada.general, isFalse);
      await repo.guardar(categorias: {'mensajes': true});
      expect(puts.map((p) => p.$1), everyElement('/api/preferencias/avisos'));
      expect(puts[0].$2, equals({'general': false}));
      await repo.guardar(
        silencio: const SilencioDeAvisos(
          activo: true,
          desde: '22:00',
          hasta: '06:00',
          zona: 'America/La_Paz',
        ),
      );
      expect(
        puts[2].$2,
        equals({
          'silencio': {'activo': true, 'desde': '22:00', 'hasta': '06:00'},
        }),
        reason: 'la zona es solo de lectura y no viaja',
      );
      expect(
        puts[1].$2,
        equals({
          'categorias': {'mensajes': true},
        }),
      );
    });
  });

  group('PreferenciasAvisosCubit', () {
    late _Repo repo;
    late PreferenciasAvisosCubit cubit;

    setUp(() {
      repo = _Repo();
      cubit = PreferenciasAvisosCubit(repo);
    });

    tearDown(() => cubit.close());

    test('carga lo que entrega el servidor', () async {
      expect(cubit.state.carga, CargaPreferencias.cargando);
      await cubit.cargar();
      expect(cubit.state.carga, CargaPreferencias.lista);
      expect(cubit.state.preferencias, _inicial);
    });

    test('cambiar el silencio lo guarda en el servidor', () async {
      await cubit.cargar();
      await cubit.cambiarSilencio(
        const SilencioDeAvisos(activo: true, desde: '21:30', hasta: '05:45'),
      );
      expect(
        repo.guardados.single.silencio,
        const SilencioDeAvisos(activo: true, desde: '21:30', hasta: '05:45'),
      );
      expect(cubit.state.preferencias!.silencio.activo, isTrue);
    });

    test('si el servidor rechaza el silencio vuelve al anterior', () async {
      await cubit.cargar();
      repo.falla = true;
      await cubit.cambiarSilencio(const SilencioDeAvisos(activo: true));
      expect(cubit.state.preferencias!.silencio.activo, isFalse);
      expect(cubit.state.fallosAlGuardar, 1);
    });

    test('horas iguales no se envían y avisa el motivo', () async {
      await cubit.cargar();
      await cubit.cambiarSilencio(
        const SilencioDeAvisos(activo: true, desde: '22:00', hasta: '22:00'),
      );
      expect(repo.guardados, isEmpty);
      expect(cubit.state.fallosAlGuardar, 1);
      expect(
        cubit.state.mensajeError,
        'La hora de inicio y la de fin no pueden ser iguales.',
      );
    });

    test('un 422 del servidor muestra su mensaje', () async {
      await cubit.cargar();
      repo.error = const ApiExcepcionServidor(422, {
        'message': 'El horario no es válido.',
      });
      await cubit.cambiarSilencio(
        const SilencioDeAvisos(activo: true, desde: '21:00', hasta: '05:00'),
      );
      expect(cubit.state.mensajeError, 'El horario no es válido.');
      expect(cubit.state.preferencias!.silencio.activo, isFalse);
    });

    test('si falla la carga queda en error y se puede reintentar', () async {
      repo.fallaAlLeer = true;
      await cubit.cargar();
      expect(cubit.state.carga, CargaPreferencias.error);
      repo.fallaAlLeer = false;
      await cubit.cargar();
      expect(cubit.state.carga, CargaPreferencias.lista);
    });

    test(
      'cambiar una categoría la guarda y queda como respondió el servidor',
      () async {
        await cubit.cargar();
        await cubit.cambiarCategoria('cancelaciones', activo: false);
        expect(repo.guardados.single.categorias, {'cancelaciones': false});
        expect(repo.guardados.single.general, isNull);
        final p = cubit.state.preferencias!;
        expect(p.categorias.first.activo, isFalse);
        expect(p.categorias[1].activo, isTrue);
      },
    );

    test(
      'es optimista: el cambio se ve antes de que el servidor responda',
      () async {
        await cubit.cargar();
        repo.espera = Completer<void>();
        final guardando = cubit.cambiarGeneral(false);
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.preferencias!.general, isFalse);
        repo.espera!.complete();
        await guardando;
        expect(cubit.state.preferencias!.general, isFalse);
      },
    );

    test('si el guardado falla, vuelve al valor anterior y lo avisa', () async {
      await cubit.cargar();
      repo.falla = true;
      await cubit.cambiarCategoria('mensajes', activo: false);
      expect(cubit.state.preferencias!.categorias[1].activo, isTrue);
      expect(cubit.state.fallosAlGuardar, 1);

      await cubit.cambiarGeneral(false);
      expect(cubit.state.preferencias!.general, isTrue);
      expect(cubit.state.fallosAlGuardar, 2);
    });

    test('al revertir no pisa otro cambio que sí se guardó', () async {
      await cubit.cargar();
      repo.espera = Completer<void>();
      repo.falla = true;
      final fallido = cubit.cambiarCategoria('mensajes', activo: false);
      await Future<void>.delayed(Duration.zero);
      // Mientras tanto, otro cambio ya visible en pantalla.
      cubit.emit(
        cubit.state.copiarCon(
          preferencias: cubit.state.preferencias!.conCategoria(
            'cancelaciones',
            activo: false,
          ),
        ),
      );
      repo.espera!.complete();
      await fallido;
      final p = cubit.state.preferencias!;
      expect(p.categorias.firstWhere((c) => c.id == 'mensajes').activo, isTrue);
      expect(
        p.categorias.firstWhere((c) => c.id == 'cancelaciones').activo,
        isFalse,
      );
    });

    test('un cambio al mismo valor no llama al servidor', () async {
      await cubit.cargar();
      await cubit.cambiarGeneral(true);
      await cubit.cambiarCategoria('mensajes', activo: true);
      await cubit.cambiarCategoria('no_existe', activo: false);
      expect(repo.guardados, isEmpty);
    });
  });

  group('PreferenciasAvisosPantalla', () {
    late _Repo repo;
    late _Ajustes ajustes;

    Future<void> abrir(
      WidgetTester tester, {
      bool android = true,
      SeccionPreferenciasDelRol? seccion,
    }) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      ajustes = _Ajustes(android: android);
      await tester.pumpWidget(
        MaterialApp(
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PreferenciasAvisosPantalla(
            repositorio: repo,
            ajustes: ajustes,
            seccionDelRol: seccion,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    setUp(() => repo = _Repo());

    testWidgets('pinta lo que entrega el servidor y aclara lo de la campana', (
      tester,
    ) async {
      await abrir(tester);
      expect(find.textContaining('sigue en la campana'), findsOneWidget);
      expect(find.text('Recibir notificaciones'), findsOneWidget);
      for (final t in ['Cancelaciones', 'Mensajes', 'Cuenta']) {
        expect(find.text(t), findsOneWidget);
      }
      expect(find.text('Cuando se cancela una solicitud'), findsOneWidget);
      // La que ignora el general lo dice.
      expect(find.textContaining('aunque las apagues'), findsOneWidget);
    });

    testWidgets('el horario de silencio se activa y se guarda en el servidor', (
      tester,
    ) async {
      await abrir(tester);
      expect(find.textContaining('Sin horario de silencio'), findsOneWidget);
      expect(find.byKey(const Key('silencio-desde')), findsOneWidget);
      await tester.tap(find.byKey(const Key('pref-silencio')));
      await tester.pumpAndSettle();
      expect(repo.guardados.single.silencio?.activo, isTrue);
      expect(
        find.textContaining(
          'No suena ninguna notificación entre 22:00 y 06:00',
        ),
        findsOneWidget,
      );
    });

    testWidgets('apagar una categoría la guarda', (tester) async {
      await abrir(tester);
      await tester.tap(find.byKey(const Key('pref-cancelaciones')));
      await tester.pumpAndSettle();
      expect(repo.guardados.single.categorias, {'cancelaciones': false});
      expect(
        tester
            .widget<Switch>(find.byKey(const Key('pref-cancelaciones')))
            .value,
        isFalse,
      );
    });

    testWidgets('si falla, el interruptor vuelve y se avisa', (tester) async {
      await abrir(tester);
      repo.falla = true;
      await tester.tap(find.byKey(const Key('pref-general')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Switch>(find.byKey(const Key('pref-general'))).value,
        isTrue,
      );
      expect(
        find.text('No pudimos guardar el cambio. Vuelve a intentarlo.'),
        findsOneWidget,
      );
    });

    testWidgets('el error de carga ofrece reintentar', (tester) async {
      repo.fallaAlLeer = true;
      await abrir(tester);
      expect(
        find.textContaining('No pudimos cargar tus preferencias'),
        findsOneWidget,
      );
      repo.fallaAlLeer = false;
      await tester.tap(find.text('Reintentar ahora'));
      await tester.pumpAndSettle();
      expect(find.text('Recibir notificaciones'), findsOneWidget);
    });

    testWidgets('en Android cada categoría enlaza a los ajustes de su canal', (
      tester,
    ) async {
      await abrir(tester);
      await tester.ensureVisible(
        find.byKey(const Key('ajustes-sistema-mensajes')),
      );
      await tester.tap(find.byKey(const Key('ajustes-sistema-mensajes')));
      expect(ajustes.abiertos, ['mensajes_v2']);
      expect(
        find.byKey(const Key('ajustes-sistema-cancelaciones')),
        findsOneWidget,
      );
    });

    testWidgets('lo propio del rol va debajo de las categorías', (
      tester,
    ) async {
      await abrir(
        tester,
        seccion: SeccionPreferenciasDelRol(
          (_) => const Text('Solicitudes del rol', key: Key('seccion-rol')),
        ),
      );
      await tester.ensureVisible(find.byKey(const Key('seccion-rol')));
      final seccion = tester.getTopLeft(find.byKey(const Key('seccion-rol')));
      final cuenta = tester.getTopLeft(find.text('Cuenta'));
      expect(seccion.dy, greaterThan(cuenta.dy));
    });

    testWidgets('sin sección del rol muestra solo lo común', (tester) async {
      await abrir(tester);
      expect(find.byKey(const Key('seccion-rol')), findsNothing);
      expect(find.text('Recibir notificaciones'), findsOneWidget);
    });

    testWidgets('en iOS no hay enlace a canales', (tester) async {
      await abrir(tester, android: false);
      expect(find.text('Ajustes del sistema'), findsNothing);
    });
  });
}
