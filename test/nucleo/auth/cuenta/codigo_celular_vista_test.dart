// Vista «Escribe el código» del celular (ADR 0045, T07). Goldens en claro y
// oscuro, a 360x640 y 412x915, con la fuente real y un reloj fijo.
// Regenerar solo estos:
//   flutter test --update-goldens test/nucleo/auth/cuenta/codigo_celular_vista_test.dart
//
// Los goldens solo corren en macOS: el render de texto difiere en Linux (CI).

import 'dart:async';
import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/codigo_celular_cubit.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/codigo_celular_vista.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

final _reloj = DateTime(2026, 11, 24, 9);
var _tiempo = _reloj;
DateTime _ahora() => _tiempo;

class _ConfirmaFalla extends VerificacionCodigoDemo {
  _ConfirmaFalla(this.falla) : super(ahora: _ahora);

  final VerificacionCodigoFalla falla;

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) async => throw falla;
}

class _Pendiente extends VerificacionCodigoDemo {
  _Pendiente() : super(ahora: _ahora);

  final puerta = Completer<void>();

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) async {
    await puerta.future;
    return super.confirmar(verificacionId: verificacionId, codigo: codigo);
  }
}

class _ExpiraAntes extends VerificacionCodigoDemo {
  _ExpiraAntes() : super(ahora: _ahora);

  @override
  Future<VerificacionIniciada> iniciar({
    required String telefono,
    required AppCuenta app,
  }) async => VerificacionIniciada(
    verificacionId: 'x',
    expiraEn: _ahora().add(const Duration(seconds: 10)),
    reenviarEn: _ahora().add(const Duration(seconds: 30)),
  );
}

class _Contador implements VerificacionCodigoRepositorio {
  _Contador(this.interno);

  final VerificacionCodigoRepositorio interno;
  int inicios = 0;
  int confirmaciones = 0;

  @override
  Future<VerificacionIniciada> iniciar({
    required String telefono,
    required AppCuenta app,
  }) {
    inicios++;
    return interno.iniciar(telefono: telefono, app: app);
  }

  @override
  Future<TokenDeVerificacion> confirmar({
    required String verificacionId,
    required String codigo,
  }) {
    confirmaciones++;
    return interno.confirmar(verificacionId: verificacionId, codigo: codigo);
  }

  @override
  Future<VerificacionIniciada> reenviar({
    required String verificacionId,
    required String telefono,
    required AppCuenta app,
  }) => interno.reenviar(
    verificacionId: verificacionId,
    telefono: telefono,
    app: app,
  );
}

Future<void> _cargarFuentes() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> f(String familia, String ruta) async {
    final c = FontLoader(familia)..addFont(rootBundle.load(ruta));
    await c.load();
  }

  await f('Manrope', 'assets/fonts/Manrope.ttf');
  await f('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf');
  await f('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
}

void main() {
  setUpAll(_cargarFuentes);

  late int verificados;
  late int cambios;
  late CodigoCelularCubit cubit;
  final abiertos = <CodigoCelularCubit>[];

  // Cierra los cubits dentro del cuerpo: el temporizador del reenvío no puede
  // quedar pendiente al terminar la prueba.
  void prueba(
    String nombre,
    Future<void> Function(WidgetTester) cuerpo, {
    bool skip = false,
  }) => testWidgets(nombre, (tester) async {
    await cuerpo(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future.wait(abiertos.map((c) => c.close())));
    abiertos.clear();
  }, skip: skip);

  CodigoCelularCubit crear(VerificacionCodigoRepositorio repo) {
    cubit = CodigoCelularCubit(repositorio: repo, ahora: _ahora);
    return cubit;
  }

  setUp(() {
    _tiempo = _reloj;
    verificados = 0;
    cambios = 0;
  });

  Future<void> montar(
    WidgetTester tester,
    CodigoCelularCubit c, {
    Size tamano = const Size(360, 640),
    bool oscuro = false,
    double escala = 1,
    bool iniciar = true,
  }) async {
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = escala;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    if (iniciar) {
      await tester.runAsync(
        () => c.iniciar('+591 70000000', AppCuenta.cliente),
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(
          modo: oscuro ? ModoVisualCampo.oscuro : ModoVisualCampo.claro,
        ),
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: BlocProvider.value(
                value: c,
                child: CodigoCelularVista(
                  telefono: '+591 70000000',
                  ahora: _ahora,
                  alVerificar: (_) => verificados++,
                  alCambiarNumero: () => cambios++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    abiertos.add(c);
  }

  Future<void> escribir(WidgetTester tester, String texto) async {
    await tester.enterText(find.byType(EditableText), texto);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 300));
  }

  final campo = find.byKey(const Key('campo-codigo-celular'));

  prueba('seis dígitos verifican y avisan una sola vez', (tester) async {
    await montar(tester, crear(VerificacionCodigoDemo(ahora: _ahora)));
    await escribir(tester, '000000');
    expect(cubit.state.fase, FaseCodigoCelular.verificado);
    expect(verificados, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(verificados, 1);
  });

  prueba('código inválido muestra el error y conserva lo escrito', (
    tester,
  ) async {
    await montar(tester, crear(VerificacionCodigoDemo(ahora: _ahora)));
    await escribir(tester, '123456');
    final l10n = AppLocalizations.of(tester.element(campo));
    expect(find.text(l10n.cuentaFallaCodigoInvalido), findsOneWidget);
    expect(find.text('123456'), findsOneWidget);
    expect(verificados, 0);
  });

  prueba('solo acepta dígitos', (tester) async {
    await montar(tester, crear(_Pendiente()));
    await tester.enterText(find.byType(EditableText), '12ab-3');
    await tester.pump();
    expect(find.text('123'), findsOneWidget);
  });

  prueba('el reenvío está deshabilitado y luego se habilita', (tester) async {
    final repo = VerificacionCodigoDemo(ahora: _ahora);
    await montar(tester, crear(repo));
    final l10n = AppLocalizations.of(tester.element(campo));
    OutlinedButton boton() => tester.widget<OutlinedButton>(
      find.byKey(const Key('enviar-otro-codigo')),
    );
    expect(boton().onPressed, isNull);
    expect(find.text(l10n.codigoCelularReenvioEn(30)), findsOneWidget);
    final c2 = CodigoCelularCubit(
      repositorio: repo,
      ahora: () => _reloj.add(const Duration(seconds: 31)),
    );
    await montar(tester, c2);
    expect(boton().onPressed, isNotNull);
    expect(find.byKey(const Key('cuenta-reenvio')), findsNothing);
  });

  prueba('el correo sin envío avisa que el canal no está disponible', (
    tester,
  ) async {
    await montar(
      tester,
      crear(VerificacionCodigoDemo(ahora: _ahora)..canalCaido = true),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(AppLocalizationsEs().codigoCelularCanalNoDisponible),
      findsOneWidget,
    );
  });

  group('cada falla ofrece «Reintentar»', () {
    final casos = <String, VerificacionCodigoRepositorio Function()>{
      'sin conexión': () =>
          VerificacionCodigoDemo(ahora: _ahora)..sinRed = true,
      'canal': () => VerificacionCodigoDemo(ahora: _ahora)..canalCaido = true,
      'desconocido': () => _ConfirmaFalla(const VerificacionErrorDesconocido()),
      'demasiados': () => _ConfirmaFalla(
        const VerificacionDemasiadosIntentos(Duration(minutes: 5)),
      ),
    };
    for (final e in casos.entries) {
      prueba(e.key, (tester) async {
        final contador = _Contador(e.value());
        await montar(tester, crear(contador));
        final confirma = e.key == 'desconocido' || e.key == 'demasiados';
        if (confirma) await escribir(tester, '111111');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('reintentar-codigo')), findsOneWidget);
        // Termina la espera por intentos, si la hay.
        _tiempo = _tiempo.add(const Duration(minutes: 6));
        await tester.pump(const Duration(seconds: 1));
        final antes = confirma ? contador.confirmaciones : contador.inicios;
        await tester.tap(find.byKey(const Key('reintentar-codigo')));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 300));
        final despues = confirma ? contador.confirmaciones : contador.inicios;
        expect(despues, antes + 1);
      });
    }
  });

  prueba('«Cambiar número» reinicia el cubit y avisa', (tester) async {
    await montar(tester, crear(VerificacionCodigoDemo(ahora: _ahora)));
    await tester.tap(find.byKey(const Key('cambiar-numero')));
    await tester.pump();
    expect(cambios, 1);
    expect(cubit.state.fase, FaseCodigoCelular.inicial);
  });

  prueba('con el cubit ya verificado, avisa una vez al montar', (tester) async {
    final c = crear(VerificacionCodigoDemo(ahora: _ahora));
    await tester.runAsync(() async {
      await c.iniciar('+591 70000000', AppCuenta.cliente);
      c.escribir('000000');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    });
    expect(c.state.fase, FaseCodigoCelular.verificado);
    await montar(tester, c, iniciar: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(verificados, 1);
  });

  prueba('la espera por intentos baja con el reloj y habilita Reintentar', (
    tester,
  ) async {
    await montar(
      tester,
      crear(
        _ConfirmaFalla(
          const VerificacionDemasiadosIntentos(Duration(minutes: 5)),
        ),
      ),
    );
    await escribir(tester, '111111');
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(campo));
    VoidCallback? alPulsar() => tester
        .widget<BotonPrincipalMarketplace>(
          find.byKey(const Key('reintentar-codigo')),
        )
        .onPressed;
    expect(find.text(l10n.codigoCelularDemasiadosMinutos(5)), findsOneWidget);
    expect(alPulsar(), isNull);
    _tiempo = _tiempo.add(const Duration(seconds: 250));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(l10n.codigoCelularDemasiadosSegundos(50)), findsOneWidget);
    expect(alPulsar(), isNull);
    _tiempo = _tiempo.add(const Duration(seconds: 60));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(l10n.cuentaDemasiadosIntentosEspera), findsOneWidget);
    expect(alPulsar(), isNotNull);
  });

  prueba('la cuenta del reenvío avanza aunque el vencimiento sea anterior', (
    tester,
  ) async {
    await montar(tester, crear(_ExpiraAntes()));
    final l10n = AppLocalizations.of(tester.element(campo));
    expect(find.text(l10n.codigoCelularReenvioEn(30)), findsOneWidget);
    _tiempo = _tiempo.add(const Duration(seconds: 15));
    // El vencimiento (10 s) ya pasó; el reenvío (30 s) sigue contando.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(l10n.codigoCelularReenvioEn(15)), findsOneWidget);
  });

  prueba('verificando bloquea el campo', (tester) async {
    await montar(tester, crear(_Pendiente()));
    await escribir(tester, '000000');
    expect(cubit.state.fase, FaseCodigoCelular.verificando);
    final campoTexto = tester.widget<TextField>(find.byType(TextField));
    expect(campoTexto.enabled, isFalse);
  });

  TextField oculto(WidgetTester t) =>
      t.widget<TextField>(find.byType(TextField));

  prueba('sin red al confirmar, las casillas siguen editables', (tester) async {
    await montar(
      tester,
      crear(_ConfirmaFalla(const VerificacionSinConexion())),
    );
    await escribir(tester, '111111');
    expect(cubit.state.fase, FaseCodigoCelular.sinConexion);
    expect(oculto(tester).enabled, isTrue);
    expect(find.text('111111'), findsOneWidget);
    await escribir(tester, '11111');
    await tester.pumpAndSettle();
    expect(cubit.state.fase, FaseCodigoCelular.esperandoCodigo);
    expect(find.byKey(const Key('reintentar-codigo')), findsNothing);
  });

  prueba('tras un código errado vuelven el foco y el teclado', (tester) async {
    final repo = _Pendiente();
    await montar(tester, crear(repo));
    await escribir(tester, '123456');
    tester.testTextInput.hide();
    await tester.runAsync(() async {
      repo.puerta.complete();
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(cubit.state.fallaCampo, FallaCampoCodigo.codigoInvalido);
    expect(tester.testTextInput.isVisible, isTrue);
    expect(find.text('123456'), findsOneWidget);
  });

  /// Una tecla sobre la casilla activa, como la manda el teclado.
  Future<void> pulsar(WidgetTester t, String digito) async {
    final v = t
        .state<EditableTextState>(find.byType(EditableText))
        .textEditingValue;
    final s = v.selection;
    t.testTextInput.updateEditingValue(
      TextEditingValue(
        text: v.text.replaceRange(s.start, s.end, digito),
        selection: TextSelection.collapsed(offset: s.start + 1),
      ),
    );
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> tocarCasilla(WidgetTester t, int casilla) async {
    await t.tap(find.bySemanticsLabel('Dígito $casilla de 6'));
    await t.pump(const Duration(milliseconds: 300));
  }

  final verificar = find.byKey(const Key('verificar-codigo'));

  VoidCallback? alVerificarCodigo(WidgetTester t) =>
      t.widget<BotonPrincipalMarketplace>(verificar).onPressed;

  Future<void> tocarVerificar(WidgetTester t) async {
    await t.ensureVisible(verificar);
    await t.tap(verificar);
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 300));
  }

  /// Un código rechazado por el servidor de demostración.
  Future<_Contador> rechazado(WidgetTester t) async {
    final repo = _Contador(VerificacionCodigoDemo(ahora: _ahora));
    await montar(t, crear(repo));
    await escribir(t, '123456');
    await t.pumpAndSettle();
    expect(repo.confirmaciones, 1);
    return repo;
  }

  prueba('el primer envío no muestra el botón y sale solo', (tester) async {
    final repo = _Contador(_Pendiente());
    await montar(tester, crear(repo));
    expect(verificar, findsNothing);
    await escribir(tester, '12345');
    await pulsar(tester, '6');
    expect(repo.confirmaciones, 1);
  });

  prueba('tras un rechazo, reescribir las seis no gasta intentos', (
    tester,
  ) async {
    final repo = await rechazado(tester);
    expect(alVerificarCodigo(tester), isNull);
    await tocarCasilla(tester, 1);
    for (final d in '987654'.split('')) {
      await pulsar(tester, d);
    }
    expect(find.text('987654'), findsOneWidget);
    expect(repo.confirmaciones, 1);
    await tocarVerificar(tester);
    expect(repo.confirmaciones, 2);
  });

  prueba('tras un rechazo, cambiar un dígito y tocar el botón', (tester) async {
    final repo = await rechazado(tester);
    await tocarCasilla(tester, 3);
    await pulsar(tester, '9');
    expect(repo.confirmaciones, 1);
    await tocarVerificar(tester);
    expect(repo.confirmaciones, 2);
  });

  prueba('«Listo» del teclado hace lo mismo que el botón', (tester) async {
    final repo = await rechazado(tester);
    await tocarCasilla(tester, 3);
    await pulsar(tester, '9');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 300));
    expect(repo.confirmaciones, 2);
  });

  prueba('pegar un código distinto confirma solo', (tester) async {
    final repo = await rechazado(tester);
    await escribir(tester, '654321');
    expect(repo.confirmaciones, 2);
  });

  prueba('falla de red: el mismo código se envía con el botón', (tester) async {
    final repo = _Contador(_ConfirmaFalla(const VerificacionSinConexion()));
    await montar(tester, crear(repo));
    await escribir(tester, '111111');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reintentar-codigo')), findsNothing);
    expect(find.byKey(const Key('enviar-otro-codigo')), findsOneWidget);
    await tocarVerificar(tester);
    expect(repo.confirmaciones, 2);
  });

  prueba('al volver a la app lo escrito sigue y un toque abre el teclado', (
    tester,
  ) async {
    await montar(tester, crear(VerificacionCodigoDemo(ahora: _ahora)));
    await escribir(tester, '123');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.testTextInput.hide();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Dígito 2 de 6'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(find.text('123'), findsOneWidget);
  });

  prueba('vencido: avisa, deja escribir y permite pedir otro', (tester) async {
    await montar(tester, crear(_ExpiraAntes()));
    final l10n = AppLocalizations.of(tester.element(campo));
    expect(find.byKey(const Key('codigo-vencido')), findsNothing);
    _tiempo = _tiempo.add(const Duration(seconds: 31));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(l10n.codigoCelularVencido), findsOneWidget);
    expect(oculto(tester).enabled, isTrue);
    final boton = tester.widget<OutlinedButton>(
      find.byKey(const Key('enviar-otro-codigo')),
    );
    expect(boton.onPressed, isNotNull);
  });

  prueba('al reenviar quedan vacías, habilitadas y con foco', (tester) async {
    await montar(tester, crear(VerificacionCodigoDemo(ahora: _ahora)));
    await escribir(tester, '123');
    _tiempo = _tiempo.add(const Duration(seconds: 31));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('enviar-otro-codigo')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 300));
    expect(cubit.state.codigo, '');
    expect(find.text('123'), findsNothing);
    expect(oculto(tester).enabled, isTrue);
    expect(oculto(tester).focusNode!.hasFocus, isTrue);
  });

  prueba('texto al 200 % sin desbordes', (tester) async {
    await montar(
      tester,
      crear(_ConfirmaFalla(const VerificacionCanalNoDisponible())),
      escala: 2,
    );
    await escribir(tester, '111111');
    expect(tester.takeException(), isNull);
  });

  prueba('el campo tiene etiqueta semántica y teclado numérico', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await montar(tester, crear(VerificacionCodigoDemo(ahora: _ahora)));
    final l10n = AppLocalizations.of(tester.element(campo));
    expect(
      find.bySemanticsLabel(RegExp(l10n.codigoCelularCampoSemantica)),
      findsWidgets,
    );
    final campoTexto = tester.widget<TextField>(find.byType(TextField));
    expect(campoTexto.keyboardType, TextInputType.number);
    expect(campoTexto.autofillHints, [AutofillHints.oneTimeCode]);
    expect(campoTexto.enableSuggestions, isFalse);
    expect(campoTexto.autocorrect, isFalse);
    handle.dispose();
  });

  group('goldens', () {
    final estados = <String, Future<void> Function(WidgetTester)>{
      'esperando': (_) async {},
      'error': (t) => escribir(t, '123456'),
      'demasiados': (t) => escribir(t, '111111'),
      'canal': (_) async {},
      'vencido': (t) async {
        _tiempo = _tiempo.add(const Duration(seconds: 31));
        await t.pump(const Duration(seconds: 1));
        await t.pumpAndSettle();
      },
    };
    final repos = <String, VerificacionCodigoRepositorio Function()>{
      'esperando': () => VerificacionCodigoDemo(ahora: _ahora),
      'error': () => VerificacionCodigoDemo(ahora: _ahora),
      'demasiados': () => _ConfirmaFalla(
        const VerificacionDemasiadosIntentos(Duration(minutes: 5)),
      ),
      'canal': () => VerificacionCodigoDemo(ahora: _ahora)..canalCaido = true,
      'vencido': _ExpiraAntes.new,
    };
    const tamanos = {'360': Size(360, 640), '412': Size(412, 915)};
    for (final estado in estados.keys) {
      for (final oscuro in [false, true]) {
        for (final t in tamanos.entries) {
          final modo = oscuro ? 'oscuro' : 'claro';
          prueba('$estado $modo ${t.key}', (tester) async {
            await montar(
              tester,
              crear(repos[estado]!()),
              tamano: t.value,
              oscuro: oscuro,
            );
            await estados[estado]!(tester);
            await tester.pump(const Duration(milliseconds: 600));
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile(
                'goldens/codigo_celular_${estado}_${modo}_${t.key}.png',
              ),
            );
          }, skip: !Platform.isMacOS);
        }
      }
    }
  });
}
