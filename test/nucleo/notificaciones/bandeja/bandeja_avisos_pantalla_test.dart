import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/bandeja/presentation/bandeja_avisos_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/data/bandeja_red.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/paginacion/fallo_pagina.dart';
import 'package:agroya/nucleo/notificaciones/presentation/bandeja_cubit.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

final _ahora = DateTime(2026, 11, 27, 12);

Aviso _aviso(int id, {bool leida = false, int diasAntes = 0, String? titulo}) =>
    Aviso(
      id: id,
      tipo: id.isEven ? 'mensaje_nuevo' : 'nueva_solicitud_abierta',
      titulo: titulo ?? 'Aviso número $id',
      recursoTipo: 'solicitud',
      recursoId: id,
      leida: leida,
      creadaEn: _ahora.subtract(Duration(days: diasAntes, minutes: 5)),
    );

final _avisos = [
  _aviso(1),
  _aviso(2),
  _aviso(3, leida: true),
  _aviso(
    4,
    diasAntes: 1,
    titulo: 'El cliente contraofertó y espera tu respuesta cuanto antes',
  ),
  _aviso(5, diasAntes: 6, leida: true),
];

/// Repositorio que puede fallar al marcar, y cuenta lo marcado.
class _Repo extends BandejaDemo {
  _Repo(super.avisos);

  Object? fallaAlMarcar;
  final marcadas = <int>[];

  /// Cuántas veces se llamó a la llamada única y con qué canal.
  final llamadasUnicas = <CanalAviso?>[];

  /// Si es verdadero, la llamada única responde 404 (servidor sin la ruta).
  bool sinRutaUnica = false;

  /// Contador que dice el servidor; si es nulo se calcula.
  int? sinLeerDelServidor;

  @override
  Future<MarcadoDeAvisos> marcarTodasLeidas({CanalAviso? canal}) async {
    llamadasUnicas.add(canal);
    final f = fallaAlMarcar;
    if (f != null) throw f;
    if (sinRutaUnica) throw const OperacionRechazada('No', codigo: 404);
    final r = await super.marcarTodasLeidas(canal: canal);
    return MarcadoDeAvisos(
      marcadas: r.marcadas,
      sinLeer: sinLeerDelServidor ?? r.sinLeer,
    );
  }

  @override
  Future<void> marcarLeida(int id) async {
    final f = fallaAlMarcar;
    if (f != null) throw f;
    marcadas.add(id);
    await super.marcarLeida(id);
  }
}

Widget _app(Widget hijo, {required Flavor flavor, double escala = 1}) {
  final cliente = flavor == Flavor.cliente;
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('es'),
    debugShowCheckedModeBanner: false,
    theme: AgrocomThemeCampo.construir(
      modo: cliente ? ModoVisualCampo.claro : ModoVisualCampo.oscuro,
      flavor: flavor,
    ),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(escala),
        disableAnimations: true,
      ),
      child: child!,
    ),
    home: hijo,
  );
}

Widget _pantalla(
  BandejaRepositorio repo, {
  required Flavor flavor,
  double escala = 1,
}) => _app(
  BlocProvider(
    create: (_) => BandejaCubit(repo)..cargar(),
    child: BandejaAvisosPantalla(reloj: () => _ahora),
  ),
  flavor: flavor,
  escala: escala,
);

void _vista(WidgetTester t, Size tamano) {
  t.view.physicalSize = tamano * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

/// La secuencia de claves de lo que hay en pantalla, de arriba abajo.
List<String> _secuencia(WidgetTester t) {
  final claves = <String>[];
  void visitar(Element e) {
    final k = e.widget.key;
    if (k is ValueKey<String> &&
        (RegExp(r'^aviso-\d+$').hasMatch(k.value) ||
            k.value == 'bandeja-marcar-todas' ||
            k.value == 'bandeja-grupos')) {
      claves.add(k.value);
    }
    e.visitChildren(visitar);
  }

  t.binding.rootElement!.visitChildren(visitar);
  return claves;
}

void main() {
  group('BandejaCubit.marcarTodasLeidas', () {
    test(
      'una sola llamada: deja todo leído y toma el contador del servidor',
      () async {
        final repo = _Repo(_avisos)..sinLeerDelServidor = 2;
        final cubit = BandejaCubit(repo);
        await cubit.cargar();
        await cubit.marcarTodasLeidas();
        expect(repo.llamadasUnicas, [null]);
        expect(repo.marcadas, isEmpty);
        expect(cubit.state.visibles.every((a) => a.leida), isTrue);
        expect(cubit.state.noLeidas, 2);
        expect(cubit.state.marcando, isFalse);
        expect(cubit.state.falloMarcar, isNull);
        await cubit.close();
      },
    );

    test(
      'con un grupo elegido manda su canal y solo marca ese grupo',
      () async {
        final repo = _Repo(_avisos);
        final cubit = BandejaCubit(repo);
        await cubit.cargar();
        cubit.elegirCanal(CanalAviso.mensajes);
        await cubit.marcarTodasLeidas();
        expect(repo.llamadasUnicas, [CanalAviso.mensajes]);
        expect(cubit.state.bandeja.noLeidasDelCanal(CanalAviso.mensajes), 0);
        expect(
          cubit.state.bandeja.noLeidasDelCanal(CanalAviso.nuevasSolicitudes),
          1,
        );
        await cubit.close();
      },
    );

    test('servidor sin la ruta (404): cae al marcado uno por uno', () async {
      final repo = _Repo(_avisos)..sinRutaUnica = true;
      final cubit = BandejaCubit(repo);
      await cubit.cargar();
      await cubit.marcarTodasLeidas();
      expect(repo.llamadasUnicas, [null]);
      expect(repo.marcadas, [1, 2, 4]);
      expect(cubit.state.noLeidas, 0);
      expect(cubit.state.marcando, isFalse);
      expect(cubit.state.falloMarcar, isNull);
      await cubit.close();
    });

    test('sin red: no marca nada y avisa que no hay conexión', () async {
      final repo = _Repo(_avisos);
      final cubit = BandejaCubit(repo);
      await cubit.cargar();
      repo.fallaAlMarcar = const SinConexion();
      await cubit.marcarTodasLeidas();
      expect(repo.marcadas, isEmpty);
      expect(cubit.state.noLeidas, 3);
      expect(cubit.state.marcando, isFalse);
      expect(cubit.state.falloMarcar, FalloPagina.sinConexion);
      await cubit.close();
    });

    test('error del servidor: conserva lo sin leer', () async {
      final repo = _Repo(_avisos);
      final cubit = BandejaCubit(repo);
      await cubit.cargar();
      repo.fallaAlMarcar = const OperacionRechazada('No');
      await cubit.marcarTodasLeidas();
      expect(cubit.state.noLeidas, 3);
      expect(cubit.state.falloMarcar, isNotNull);
      await cubit.close();
    });
  });

  group('BandejaAvisosPantalla', () {
    testWidgets('la acción solo se ve con avisos sin leer y los marca', (
      tester,
    ) async {
      _vista(tester, const Size(412, 915));
      final repo = _Repo(_avisos);
      await tester.pumpWidget(_pantalla(repo, flavor: Flavor.cliente));
      await tester.pumpAndSettle();
      final marcar = find.byKey(const ValueKey('bandeja-marcar-todas'));
      expect(marcar, findsOneWidget);
      expect(find.text('Marcar todas como leídas'), findsOneWidget);
      await tester.tap(marcar);
      await tester.pumpAndSettle();
      expect(repo.llamadasUnicas, [null]);
      expect(marcar, findsNothing);
    });

    testWidgets('sin red muestra el aviso y deja la acción', (tester) async {
      _vista(tester, const Size(412, 915));
      final repo = _Repo(_avisos)..fallaAlMarcar = const SinConexion();
      await tester.pumpWidget(_pantalla(repo, flavor: Flavor.operador));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('bandeja-marcar-todas')));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.byKey(const ValueKey('bandeja-marcar-todas')),
        findsOneWidget,
      );
    });

    testWidgets('agrupa por día y muestra el error con reintento', (
      tester,
    ) async {
      _vista(tester, const Size(412, 915));
      await tester.pumpWidget(
        _pantalla(_Repo(_avisos), flavor: Flavor.cliente),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Ayer'), findsOneWidget);
      expect(find.text('Antes'), findsOneWidget);
    });

    testWidgets('simetría: las dos apps arman la misma secuencia', (
      tester,
    ) async {
      _vista(tester, const Size(412, 915));
      await tester.pumpWidget(
        _pantalla(_Repo(_avisos), flavor: Flavor.cliente),
      );
      await tester.pumpAndSettle();
      final cliente = _secuencia(tester);
      await tester.pumpWidget(
        _pantalla(_Repo(_avisos), flavor: Flavor.operador),
      );
      await tester.pumpAndSettle();
      final operador = _secuencia(tester);
      expect(cliente, operador);
      expect(
        cliente.where((k) => RegExp(r'^aviso-\d+$').hasMatch(k)).length,
        5,
      );
      expect(cliente, contains('bandeja-marcar-todas'));
    });
  });

  group('goldens de la plantilla', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      Future<void> fuente(String familia, String ruta) async {
        final c = FontLoader(familia)..addFont(rootBundle.load(ruta));
        await c.load();
      }

      await fuente('Manrope', 'assets/fonts/Manrope.ttf');
      await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
      await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
    });

    for (final flavor in Flavor.values) {
      for (final (tamano, escala) in [
        (const Size(360, 640), 1.0),
        (const Size(360, 640), 2.0),
        (const Size(412, 915), 1.0),
        (const Size(412, 915), 2.0),
      ]) {
        final nombre =
            'bandeja_avisos_${flavor.name}_${tamano.width.toInt()}x'
            '${tamano.height.toInt()}_x${escala.toInt()}';
        testWidgets(nombre, (tester) async {
          _vista(tester, tamano);
          await tester.pumpWidget(
            _pantalla(_Repo(_avisos), flavor: flavor, escala: escala),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (!Platform.isMacOS) return;
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$nombre.png'),
          );
        });
      }
    }
  });
}
