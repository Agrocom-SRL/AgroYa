// Registro común (ADR 0060, fase 1c) en el cliente (ADR 0045, T13): flujo
// completo, casillas legales en el primer paso, empresa opcional, fallas con
// su salida y goldens en claro y oscuro a 360x640 y 412x915 con la fuente
// real. Regenerar solo estos:
//   flutter test --update-goldens test/cliente/acceso/registro_celular_pantalla_test.dart
//
// Los goldens solo corren en macOS: el render de texto difiere en Linux (CI).

import 'dart:async';
import 'dart:io' show Platform;

import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/acceso/presentation/contenido_acceso_cliente.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/auth/registro/presentation/registro_pantalla.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

final _reloj = DateTime(2026, 11, 24, 9);
DateTime _ahora() => _reloj;

class _Acceso implements AccesoCliente {
  Object? falla;
  Completer<void>? puerta;
  int llamadas = 0;
  DatosRegistroConCelular? ultimos;

  @override
  Future<RegistroClienteResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    llamadas++;
    ultimos = datos;
    await puerta?.future;
    final f = falla;
    if (f != null) throw f;
    return const RegistroClienteResultado(
      sesion: SesionCliente(nombre: 'Ana Pérez', usuario: ''),
      siguiente: [
        PasoPendienteRegistro.documento,
        PasoPendienteRegistro.correo,
      ],
    );
  }

  @override
  noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Legal implements LegalRepositorio {
  Object? falla;
  @override
  Future<VersionesLegales> vigentes() async {
    if (falla != null) throw falla!;
    return LegalDemo.vigentesDemo;
  }
}

class _Store implements PrerregistroStore {
  Prerregistro? valor;
  @override
  Future<void> guardar({
    required String nombre,
    required String apellido,
  }) async =>
      valor = Prerregistro(nombre: nombre.trim(), apellido: apellido.trim());
  @override
  Future<Prerregistro?> leer() async => valor;
  @override
  Future<void> borrar() async => valor = null;
  @override
  Future<void> guardarTelefono(String telefono) async {
    final v = valor;
    if (v != null) {
      valor = Prerregistro(
        nombre: v.nombre,
        apellido: v.apellido,
        telefono: telefono,
      );
    }
  }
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

  late _Acceso acceso;
  late _Legal legal;
  late _Store store;
  SesionCliente? entro;
  var salio = 0;

  setUp(() {
    acceso = _Acceso();
    legal = _Legal();
    store = _Store();
    entro = null;
    salio = 0;
  });

  Future<void> asentar(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> montar(
    WidgetTester tester, {
    Size tamano = const Size(360, 640),
    bool oscuro = false,
    double escala = 1,
  }) async {
    tester.view.physicalSize = tamano * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = escala;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ConfiguracionDeApp>.value(
            value: configuracionCliente,
          ),
          RepositoryProvider<LegalRepositorio>.value(value: legal),
          RepositoryProvider<VerificacionCodigoRepositorio>.value(
            value: VerificacionCodigoDemo(ahora: _ahora),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(
            modo: oscuro ? ModoVisualCampo.oscuro : ModoVisualCampo.claro,
          ),
          home: RegistroPantalla<SesionCliente>(
            acceso: acceso,
            alEntrar: (s) => entro = s,
            alVolver: () => salio++,
            prerregistro: store,
            ahora: _ahora,
          ),
        ),
      ),
    );
    await asentar(tester);
  }

  Future<void> cerrar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }

  AppLocalizations l10n(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(Scaffold).first));

  Future<void> tocar(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await asentar(tester);
  }

  Future<void> marcar(WidgetTester tester) async {
    await tocar(tester, find.byKey(const Key('registro-mayor-de-edad')));
    await tocar(
      tester,
      find.descendant(
        of: find.byKey(const Key('registro-acepta-legal')),
        matching: find.byType(Checkbox),
      ),
    );
  }

  /// Nombre, apellido y, si [empresa], la razón social; con [aceptar], las
  /// casillas legales del primer paso; y «Continuar».
  Future<void> alNombre(
    WidgetTester tester, {
    bool aceptar = true,
    String? empresa,
  }) async {
    await tester.enterText(find.byKey(const Key('paso-nombre-nombre')), 'Ana');
    await tester.enterText(
      find.byKey(const Key('paso-nombre-apellido')),
      'Pérez',
    );
    if (empresa != null) {
      await tester.enterText(
        find.byKey(const Key('paso-nombre-empresa')),
        empresa,
      );
    }
    await tester.pump();
    if (aceptar) await marcar(tester);
    await tocar(tester, find.byKey(const Key('paso-nombre-continuar')));
  }

  Future<void> alCodigo(WidgetTester tester, {String? empresa}) async {
    await alNombre(tester, empresa: empresa);
    await tester.enterText(
      find.byKey(const Key('paso-celular-correo')),
      'ana@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('registro-otro-celular')),
      '70000000',
    );
    await tester.enterText(
      find.byKey(const Key('registro-cedula')),
      '1234567 LP',
    );
    await tester.pump();
    await tocar(tester, find.byKey(const Key('paso-celular-enviar')));
  }

  Future<void> escribirCodigo(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('campo-codigo-celular')),
      '000000',
    );
    await asentar(tester);
  }

  testWidgets('flujo feliz: nombre, correo, código y cuenta creada', (
    tester,
  ) async {
    await montar(tester);
    expect(find.byKey(const Key('paso-nombre-continuar')), findsOneWidget);
    await alCodigo(tester);
    expect(find.byKey(const Key('campo-codigo-celular')), findsOneWidget);
    await escribirCodigo(tester);
    expect(acceso.llamadas, 1);
    expect(acceso.ultimos?.empresa, isNull);
    expect(entro?.nombre, 'Ana Pérez');
    expect(store.valor, isNull);
    await cerrar(tester);
  });

  testWidgets('la razón social opcional viaja al crear la cuenta', (
    tester,
  ) async {
    await montar(tester, tamano: const Size(412, 1200));
    expect(find.text(l10n(tester).registroEmpresaCliente), findsOneWidget);
    await alCodigo(tester, empresa: '  Agropecuaria Los Andes ');
    await escribirCodigo(tester);
    expect(acceso.ultimos?.empresa, 'Agropecuaria Los Andes');
    await cerrar(tester);
  });

  testWidgets(
    '«Cambiar el correo» precarga el correo y el celular sin el +591',
    (tester) async {
      await montar(tester);
      await alCodigo(tester);
      await tocar(tester, find.byKey(const Key('cambiar-numero')));
      expect(find.byKey(const Key('paso-celular-correo')), findsOneWidget);
      expect(find.text('ana@example.com'), findsOneWidget);
      expect(find.text('700 00 000'), findsOneWidget);
      expect(find.textContaining('+591700'), findsNothing);
      await cerrar(tester);
    },
  );

  testWidgets('sin las casillas del primer paso no se sigue y se avisa', (
    tester,
  ) async {
    // Alto de sobra: con las casillas el formulario es más largo.
    await montar(tester, tamano: const Size(412, 1200));
    await alNombre(tester, aceptar: false);
    expect(find.byKey(const Key('paso-celular-enviar')), findsNothing);
    expect(find.text(l10n(tester).registroLegalAceptoFalta), findsOneWidget);
    await marcar(tester);
    await tocar(tester, find.byKey(const Key('paso-nombre-continuar')));
    expect(find.byKey(const Key('paso-celular-enviar')), findsOneWidget);
    await cerrar(tester);
  });

  testWidgets('el celular se ve sin desplazar en 360x640, también con el '
      'teclado abierto', (tester) async {
    await montar(tester);
    await alNombre(tester);
    final celular = find.byKey(const Key('registro-otro-celular'));
    final correo = find.byKey(const Key('paso-celular-correo'));
    expect(tester.getBottomLeft(celular).dy, lessThanOrEqualTo(640));
    expect(
      tester.getTopLeft(celular).dy,
      lessThan(tester.getTopLeft(correo).dy),
    );
    expect(find.text(l10n(tester).registroCelularEtiqueta), findsOneWidget);
    expect(
      find.text(l10n(tester).registroCelularContactoAyuda),
      findsOneWidget,
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: 560);
    await asentar(tester);
    expect(tester.getBottomLeft(celular).dy, lessThanOrEqualTo(640 - 280));
    await cerrar(tester);
  });

  testWidgets('ya tiene cuenta: el aviso queda bajo el celular', (
    tester,
  ) async {
    acceso.falla = const RegistroCuentaYaRegistrada();
    await montar(tester);
    await alCodigo(tester);
    await escribirCodigo(tester);
    expect(
      find.descendant(
        of: find.byKey(const Key('registro-otro-celular')),
        matching: find.text(l10n(tester).registroContactoYaRegistrado),
      ),
      findsOneWidget,
    );
    await cerrar(tester);
  });

  testWidgets('ya tiene cuenta: «Iniciar sesión» lleva al ingreso', (
    tester,
  ) async {
    acceso.falla = const RegistroCuentaYaRegistrada();
    await montar(tester);
    await alCodigo(tester);
    await escribirCodigo(tester);
    expect(
      find.byKey(const Key('paso-celular-ya-tiene-cuenta')),
      findsOneWidget,
    );
    await tocar(tester, find.byKey(const Key('paso-celular-iniciar-sesion')));
    expect(salio, 1);
    await cerrar(tester);
  });

  for (final caso in <(String, Object, String Function(AppLocalizations))>[
    (
      'sin conexión',
      const RegistroSinConexion(),
      (l) => l.cuentaFallaSinConexion,
    ),
    (
      'demasiados intentos',
      const RegistroDemasiadosIntentos(esperaSegundos: 90),
      (l) => l.codigoCelularDemasiadosMinutos(2),
    ),
    (
      'no disponible',
      const RegistroNoDisponible(),
      (l) => l.codigoCelularCanalNoDisponible,
    ),
    (
      'desconocida',
      const RegistroDesconocido(),
      (l) => l.cuentaFallaDesconocida,
    ),
  ]) {
    testWidgets('falla ${caso.$1}: mensaje y «Reintentar» que crea la cuenta', (
      tester,
    ) async {
      acceso.falla = caso.$2;
      await montar(tester);
      await alCodigo(tester);
      await escribirCodigo(tester);
      expect(find.text(caso.$3(l10n(tester))), findsOneWidget);
      acceso.falla = null;
      await tocar(tester, find.byKey(const Key('registro-celular-reintentar')));
      expect(acceso.llamadas, 2);
      expect(entro, isNotNull);
      await cerrar(tester);
    });
  }

  testWidgets('token inválido vuelve al correo con su aviso', (tester) async {
    acceso.falla = const RegistroTokenInvalido();
    await montar(tester);
    await alCodigo(tester);
    await escribirCodigo(tester);
    expect(find.byKey(const Key('paso-celular-enviar')), findsOneWidget);
    expect(
      find.text(l10n(tester).registroCelularTokenInvalido),
      findsOneWidget,
    );
    await cerrar(tester);
  });

  testWidgets('versión legal desactualizada: acepta de nuevo y reintenta', (
    tester,
  ) async {
    acceso.falla = const RegistroVersionLegalDesactualizada(
      LegalDemo.vigentesNuevasDemo,
    );
    await montar(tester);
    await alCodigo(tester);
    await escribirCodigo(tester);
    expect(find.byKey(const Key('registro-legal-cambiaron')), findsOneWidget);
    await tocar(tester, find.byKey(const Key('registro-celular-continuar')));
    expect(acceso.llamadas, 1);
    acceso.falla = null;
    await marcar(tester);
    await tocar(tester, find.byKey(const Key('registro-celular-continuar')));
    expect(acceso.llamadas, 2);
    expect(entro, isNotNull);
    await cerrar(tester);
  });

  testWidgets('versiones no disponibles: error con «Reintentar»', (
    tester,
  ) async {
    legal.falla = const LegalExcepcion(MotivoFalloLegal.desconocido);
    await montar(tester);
    expect(find.text(l10n(tester).registroLegalError), findsOneWidget);
    legal.falla = null;
    await tocar(tester, find.byKey(const Key('registro-celular-reintentar')));
    expect(find.byKey(const Key('paso-nombre-continuar')), findsOneWidget);
    await cerrar(tester);
  });

  testWidgets('«atrás» retrocede un paso y en el primero sale', (tester) async {
    await montar(tester);
    await alCodigo(tester);
    expect(find.byKey(const Key('campo-codigo-celular')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await asentar(tester);
    expect(find.byKey(const Key('paso-celular-enviar')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await asentar(tester);
    expect(find.byKey(const Key('paso-nombre-continuar')), findsOneWidget);
    expect(salio, 0);
    await tester.binding.handlePopRoute();
    await asentar(tester);
    expect(salio, 1);
    await cerrar(tester);
  });

  testWidgets('texto al 200 % sin desbordes en los pasos', (tester) async {
    await montar(tester, escala: 2);
    expect(tester.takeException(), isNull);
    await marcar(tester);
    expect(tester.takeException(), isNull);
    await alNombre(tester, aceptar: false);
    expect(tester.takeException(), isNull);
    await cerrar(tester);
  });

  // Goldens.
  final saltar = !Platform.isMacOS;
  for (final oscuro in [false, true]) {
    for (final tamano in const [Size(360, 640), Size(412, 915)]) {
      final sufijo =
          '${oscuro ? 'oscuro' : 'claro'}_${tamano.width.toInt()}x${tamano.height.toInt()}';
      Future<void> comparar(WidgetTester tester, String nombre) async {
        await expectLater(
          find.byType(RegistroPantalla<SesionCliente>),
          matchesGoldenFile('goldens/registro_celular_${nombre}_$sufijo.png'),
        );
      }

      testWidgets('golden nombre $sufijo', skip: saltar, (tester) async {
        await montar(tester, tamano: tamano, oscuro: oscuro);
        if (tamano.height > 900) {
          // El paso cabe entero: «Continuar» se ve sin desplazarse.
          expect(
            tester
                .getRect(find.byKey(const Key('paso-nombre-continuar')))
                .bottom,
            lessThanOrEqualTo(tamano.height),
          );
        }
        await comparar(tester, 'nombre');
        await cerrar(tester);
      });
      testWidgets('golden celular $sufijo', skip: saltar, (tester) async {
        await montar(tester, tamano: tamano, oscuro: oscuro);
        await alNombre(tester);
        await comparar(tester, 'celular');
        await cerrar(tester);
      });
      testWidgets('golden codigo $sufijo', skip: saltar, (tester) async {
        await montar(tester, tamano: tamano, oscuro: oscuro);
        await alCodigo(tester);
        await comparar(tester, 'codigo');
        await cerrar(tester);
      });
      testWidgets('golden creando $sufijo', skip: saltar, (tester) async {
        acceso.puerta = Completer<void>();
        await montar(tester, tamano: tamano, oscuro: oscuro);
        await alCodigo(tester);
        await escribirCodigo(tester);
        await comparar(tester, 'creando');
        acceso.puerta!.complete();
        await asentar(tester);
        await cerrar(tester);
      });
      testWidgets('golden falla $sufijo', skip: saltar, (tester) async {
        acceso.falla = const RegistroSinConexion();
        await montar(tester, tamano: tamano, oscuro: oscuro);
        await alCodigo(tester);
        await escribirCodigo(tester);
        await comparar(tester, 'falla');
        await cerrar(tester);
      });
    }
  }
}
