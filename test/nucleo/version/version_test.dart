// Versión mínima de la app (ADR 0099): comparación, mapeo, cabeceras y 426
// de ApiClient, cubit y la pantalla «Actualiza AgroYa».
//
// Regenerar: bin/tests-goldens --actualizar test/nucleo/version/version_test.dart
// Los goldens solo se comparan en macOS.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/api/api_excepcion.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/version/data/version_demo.dart';
import 'package:agroya/nucleo/version/data/version_red.dart';
import 'package:agroya/nucleo/version/domain/version.dart';
import 'package:agroya/nucleo/version/presentation/actualiza_pantalla.dart';
import 'package:agroya/nucleo/version/presentation/compuerta_version.dart';
import 'package:agroya/nucleo/version/presentation/version_cubit.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Servidor falso mínimo: una respuesta fija y las cabeceras recibidas.
class ServidorFalso implements HttpClientAdapter {
  int _estado = 200;
  Object? _cuerpo = <String, Object>{};
  RequestOptions? ultimaPeticion;

  void responder(
    String metodo,
    String ruta, {
    int estado = 200,
    Object? cuerpo,
  }) {
    _estado = estado;
    _cuerpo = cuerpo;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    ultimaPeticion = options;
    return ResponseBody.fromString(
      jsonEncode(_cuerpo),
      _estado,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class TokenEnMemoria implements TokenStore {
  TokenEnMemoria(this.token);
  String? token;

  @override
  Future<String?> leerToken() async => token;

  @override
  Future<void> guardarToken(String valor) async => token = valor;

  @override
  Future<void> borrarToken() async => token = null;
}

class _Repo implements VersionRepositorio {
  _Repo(this.respuesta);
  Object respuesta;
  int llamadas = 0;

  @override
  Future<ExigenciaVersion> consultar({
    required String app,
    required String plataforma,
  }) async {
    llamadas++;
    final r = respuesta;
    if (r is Exception) throw r;
    return r as ExigenciaVersion;
  }
}

ExigenciaVersion _exigencia(String minima, String recomendada) =>
    ExigenciaVersion(
      minima: minima,
      recomendada: recomendada,
      urlTienda: 'https://tienda.test/agroya',
    );

VersionCubit _cubit(_Repo repo, {String version = '1.2.0'}) => VersionCubit(
  repo,
  app: 'cliente',
  plataforma: 'android',
  versionActual: () async => version,
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    Future<void> fuente(String familia, String ruta) async {
      final cargador = FontLoader(familia)..addFont(rootBundle.load(ruta));
      await cargador.load();
    }

    await fuente('Manrope', 'assets/fonts/Manrope.ttf');
    await fuente('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
    await fuente('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
  });

  group('VersionSemver', () {
    test('compara por mayor, menor y parche', () {
      final v = VersionSemver.tryParse;
      expect(v('1.2.3')! < v('1.2.4')!, isTrue);
      expect(v('1.10.0')! < v('1.9.9')!, isFalse);
      expect(v('2.0.0')! < v('10.0.0')!, isTrue);
      expect(v('1.2.3'), v('1.2.3'));
    });

    test('tolera sufijos y rechaza basura', () {
      expect(VersionSemver.tryParse('1.2.3+45'), const VersionSemver(1, 2, 3));
      expect(VersionSemver.tryParse('1.2'), const VersionSemver(1, 2, 0));
      expect(VersionSemver.tryParse('abc'), isNull);
      expect(VersionSemver.tryParse(null), isNull);
    });
  });

  group('MapeoVersion', () {
    test('lee el cuerpo de GET /api/apps/version', () {
      final e = MapeoVersion.exigencia({
        'minima': '1.0.0',
        'recomendada': '1.1.0',
        'url_tienda': 'https://tienda.test',
      });
      expect(e, _exigenciaCon('1.0.0', '1.1.0', 'https://tienda.test'));
    });

    test('cuerpo incompleto da null', () {
      expect(MapeoVersion.exigencia({'minima': '1.0.0'}), isNull);
      expect(MapeoVersion.exigencia('x'), isNull);
    });

    test('reconoce el 426', () {
      expect(
        MapeoVersion.esActualizacionRequerida({
          'codigo': 'actualizacion_requerida',
        }),
        isTrue,
      );
      expect(
        MapeoVersion.esActualizacionRequerida({'codigo': 'otro'}),
        isFalse,
      );
      expect(
        MapeoVersion.urlTienda({'url_tienda': 'https://t.test'}),
        'https://t.test',
      );
    });
  });

  group('ApiClient', () {
    test('envía X-App, X-App-Plataforma y X-App-Version', () async {
      final servidor = ServidorFalso()
        ..responder('GET', '/api/apps/version', cuerpo: {});
      final api = ApiClient(
        baseUrl: 'http://api.prueba',
        tokenStore: TokenEnMemoria(null),
        dio: Dio(BaseOptions(baseUrl: 'http://api.prueba'))
          ..httpClientAdapter = servidor,
        flavor: Flavor.operador,
        plataforma: 'ios',
        version: () async => '1.4.2',
      );
      await api.get('/api/apps/version');
      final cabeceras = servidor.ultimaPeticion!.headers;
      expect(cabeceras['X-App'], 'operador');
      expect(cabeceras['X-App-Plataforma'], 'ios');
      expect(cabeceras['X-App-Version'], '1.4.2');
    });

    test('un 426 avisa con la url de la tienda y lanza la excepción', () async {
      final servidor = ServidorFalso()
        ..responder(
          'GET',
          '/api/solicitudes',
          estado: 426,
          cuerpo: {
            'codigo': 'actualizacion_requerida',
            'minima': '2.0.0',
            'url_tienda': 'https://tienda.test/x',
          },
        );
      final api = ApiClient(
        baseUrl: 'http://api.prueba',
        tokenStore: TokenEnMemoria(null),
        dio: Dio(BaseOptions(baseUrl: 'http://api.prueba'))
          ..httpClientAdapter = servidor,
      );
      String? url;
      api.alActualizacionRequerida = (u) => url = u;
      await expectLater(
        api.get('/api/solicitudes'),
        throwsA(isA<ApiExcepcionServidor>()),
      );
      expect(url, 'https://tienda.test/x');
    });
  });

  group('VersionCubit', () {
    test('bajo la mínima bloquea', () async {
      final c = _cubit(_Repo(_exigencia('1.3.0', '1.4.0')));
      await c.consultar();
      expect(c.state.fase, FaseVersion.bloqueada);
      expect(c.state.urlTienda, 'https://tienda.test/agroya');
    });

    test('bajo la recomendada avisa una sola vez por arranque', () async {
      final c = _cubit(_Repo(_exigencia('1.0.0', '1.3.0')));
      await c.consultar();
      expect(c.state.fase, FaseVersion.recomendada);
      c.ahoraNo();
      expect(c.state.fase, FaseVersion.libre);
      await c.consultar();
      expect(c.state.fase, FaseVersion.libre);
    });

    test('al día queda libre', () async {
      final c = _cubit(_Repo(_exigencia('1.0.0', '1.2.0')));
      await c.consultar();
      expect(c.state.fase, FaseVersion.libre);
    });

    test('si la consulta falla no bloquea ni avisa', () async {
      final c = _cubit(_Repo(const VersionExcepcion()));
      await c.consultar();
      expect(c.state.fase, FaseVersion.libre);
    });

    test('un 426 bloquea con la url recibida', () {
      final c = _cubit(_Repo(_exigencia('1.0.0', '1.0.0')));
      c.exigirActualizacion('https://tienda.test/426');
      expect(c.state.fase, FaseVersion.bloqueada);
      expect(c.state.urlTienda, 'https://tienda.test/426');
    });

    test('la demo nunca bloquea', () async {
      final c = VersionCubit(
        VersionDemo(),
        app: 'cliente',
        plataforma: 'android',
        versionActual: () async => '0.0.1',
      );
      await c.consultar();
      expect(c.state.fase, FaseVersion.libre);
    });
  });

  group('CompuertaVersion', () {
    testWidgets('bloqueada muestra la pantalla y abre la tienda', (
      tester,
    ) async {
      final c = _cubit(_Repo(_exigencia('1.3.0', '1.4.0')));
      Uri? abierta;
      await _montar(
        tester,
        CompuertaVersion(
          cubit: c,
          rol: RolApp.cliente,
          abridor: (u) async {
            abierta = u;
            return true;
          },
          child: const Text('DENTRO'),
        ),
        const Size(412, 915),
      );
      await tester.pump();
      expect(find.text('DENTRO'), findsNothing);
      expect(find.text('Actualiza AgroYa'), findsOneWidget);
      expect(
        find.text('Esta versión ya no funciona. Actualiza la app para seguir.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('version-actualizar')));
      expect(abierta, Uri.parse('https://tienda.test/agroya'));
    });

    testWidgets('recomendada deja la app y «Ahora no» cierra el aviso', (
      tester,
    ) async {
      final c = _cubit(_Repo(_exigencia('1.0.0', '1.3.0')));
      await _montar(
        tester,
        CompuertaVersion(
          cubit: c,
          rol: RolApp.operador,
          child: const Text('DENTRO'),
        ),
        const Size(412, 915),
      );
      await tester.pump();
      expect(find.text('DENTRO'), findsOneWidget);
      expect(find.text('Hay una versión nueva de AgroYa'), findsOneWidget);
      await tester.tap(find.byKey(const Key('version-aviso-ahora-no')));
      await tester.pump();
      expect(find.byKey(const Key('version-aviso')), findsNothing);
      expect(find.text('DENTRO'), findsOneWidget);
    });

    testWidgets('sin cubit solo muestra la app', (tester) async {
      await _montar(
        tester,
        const CompuertaVersion(
          cubit: null,
          rol: RolApp.cliente,
          child: Text('DENTRO'),
        ),
        const Size(412, 915),
      );
      expect(find.text('DENTRO'), findsOneWidget);
    });
  });

  group('ActualizaPantalla goldens', () {
    for (final ancho in [360.0, 412.0]) {
      for (final (modo, nombre) in [
        (ModoVisualCampo.claro, 'claro'),
        (ModoVisualCampo.oscuro, 'oscuro'),
      ]) {
        testWidgets('golden operador $nombre ${ancho.toInt()}', (tester) async {
          await _montar(
            tester,
            ActualizaPantalla(rol: RolApp.operador, alActualizar: () {}),
            Size(ancho, 800),
            modo: modo,
          );
          expect(tester.takeException(), isNull);
          if (!Platform.isMacOS) return;
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/actualiza_operador_${nombre}_${ancho.toInt()}.png',
            ),
          );
        });
      }
    }
    for (final ancho in [360.0, 412.0]) {
      testWidgets('golden cliente claro ${ancho.toInt()}', (tester) async {
        await _montar(
          tester,
          ActualizaPantalla(rol: RolApp.cliente, alActualizar: () {}),
          Size(ancho, 800),
          flavor: Flavor.cliente,
        );
        expect(tester.takeException(), isNull);
        if (!Platform.isMacOS) return;
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/actualiza_cliente_claro_${ancho.toInt()}.png',
          ),
        );
      });
    }
    for (final ancho in [360.0, 412.0]) {
      testWidgets('golden aviso recomendada claro ${ancho.toInt()}', (
        tester,
      ) async {
        final c = _cubit(_Repo(_exigencia('1.0.0', '1.3.0')));
        await _montar(
          tester,
          CompuertaVersion(
            cubit: c,
            rol: RolApp.cliente,
            child: const Scaffold(body: Center(child: Text('AgroYa'))),
          ),
          Size(ancho, 800),
          flavor: Flavor.cliente,
        );
        await tester.pump();
        expect(find.byKey(const Key('version-aviso')), findsOneWidget);
        expect(tester.takeException(), isNull);
        if (!Platform.isMacOS) return;
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/aviso_version_claro_${ancho.toInt()}.png'),
        );
      });
    }
  });
}

ExigenciaVersion _exigenciaCon(String m, String r, String u) =>
    ExigenciaVersion(minima: m, recomendada: r, urlTienda: u);

Future<void> _montar(
  WidgetTester tester,
  Widget pantalla,
  Size tamano, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Flavor flavor = Flavor.operador,
}) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: pantalla,
    ),
  );
  await tester.pump();
}
