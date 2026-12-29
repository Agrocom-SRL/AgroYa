// Vistas «¿Cómo te llamas?» y «¿Cuál es tu correo?» del registro (T08, ADR
// 0045; solo correo desde ADR 0053): validación local, normalización, estados, semántica y
// goldens en claro y oscuro.
//
// Regenerar: flutter test --update-goldens test/nucleo/auth/cuenta/pasos_registro_vista_test.dart
// Los goldens solo se comparan en macOS.

import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/campo_otro_contacto.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/paso_celular_vista.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/paso_nombre_vista.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

const _chico = Size(360, 640);
const _grande = Size(412, 915);
final bool _conGoldens = Platform.isMacOS;

Future<void> _montar(
  WidgetTester tester,
  Widget vista, {
  Flavor flavor = Flavor.cliente,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Size tamano = _grande,
  double escala = 1,
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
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
        data: MediaQuery.of(context).copyWith(
          disableAnimations: true,
          textScaler: TextScaler.linear(escala),
        ),
        child: child!,
      ),
      home: Scaffold(body: SafeArea(child: vista)),
    ),
  );
  // El cambio de tema anima (AnimatedTheme): se deja asentar.
  await tester.pump(const Duration(milliseconds: 500));
}

Finder _campo(String clave) => find.descendant(
  of: find.byKey(Key(clave)),
  matching: find.byType(TextField),
);

Future<void> _escribir(WidgetTester t, String clave, String v) async {
  await t.enterText(_campo(clave), v);
  await t.pumpAndSettle();
}

/// Confirma desde el teclado (la acción del campo enfocado).
Future<void> _confirmarTeclado(WidgetTester t, TextInputAction accion) async {
  await t.testTextInput.receiveAction(accion);
  await t.pumpAndSettle();
}

bool _activo(WidgetTester t, String clave) =>
    t.widget<BotonPrincipalMarketplace>(find.byKey(Key(clave))).onPressed !=
    null;

Future<void> _tocar(WidgetTester t, String clave) async {
  await t.ensureVisible(find.byKey(Key(clave)));
  await t.tap(find.byKey(Key(clave)));
  await t.pumpAndSettle();
}

Future<void> _golden(WidgetTester tester, String nombre) async {
  if (!_conGoldens) return;
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$nombre.png'),
  );
}

/// Recoge los textos anunciados al lector de pantalla.
List<String> _interceptarAnuncios(WidgetTester tester) {
  final anuncios = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (mensaje) async {
      final m = mensaje as Map<Object?, Object?>;
      if (m['type'] == 'announce') {
        anuncios.add(
          (m['data']! as Map<Object?, Object?>)['message']! as String,
        );
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return anuncios;
}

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

  group('Paso nombre', () {
    testWidgets('vacío o con espacios muestra los errores y no continúa', (
      tester,
    ) async {
      final entregas = <List<String>>[];
      await _montar(
        tester,
        PasoNombreVista(alContinuar: (n, a) => entregas.add([n, a])),
      );
      expect(_activo(tester, 'paso-nombre-continuar'), isFalse);
      await _escribir(tester, 'paso-nombre-nombre', '   ');
      await _escribir(tester, 'paso-nombre-apellido', '  ');
      expect(_activo(tester, 'paso-nombre-continuar'), isFalse);
      // Confirmar desde el teclado explica qué falta.
      await _confirmarTeclado(tester, TextInputAction.done);
      expect(find.text('Escribe tu nombre.'), findsOneWidget);
      expect(find.text('Escribe tu apellido.'), findsOneWidget);
      expect(entregas, isEmpty);
    });

    testWidgets('continuar se habilita con los dos campos; «siguiente» pasa '
        'al apellido y se capitaliza por palabra', (tester) async {
      final entregas = <List<String>>[];
      await _montar(
        tester,
        PasoNombreVista(alContinuar: (n, a) => entregas.add([n, a])),
      );
      for (final clave in ['paso-nombre-nombre', 'paso-nombre-apellido']) {
        expect(
          tester.widget<TextField>(_campo(clave)).textCapitalization,
          TextCapitalization.words,
        );
      }
      await _escribir(tester, 'paso-nombre-nombre', 'Ana María');
      expect(_activo(tester, 'paso-nombre-continuar'), isFalse);
      await _confirmarTeclado(tester, TextInputAction.next);
      expect(
        tester
            .widget<TextField>(_campo('paso-nombre-apellido'))
            .focusNode!
            .hasFocus,
        isTrue,
      );
      await _escribir(tester, 'paso-nombre-apellido', 'Pérez');
      expect(_activo(tester, 'paso-nombre-continuar'), isTrue);
      await _tocar(tester, 'paso-nombre-continuar');
      expect(entregas.single, ['Ana María', 'Pérez']);
    });

    testWidgets('81 caracteres es demasiado largo; 80 pasa', (tester) async {
      final entregas = <List<String>>[];
      await _montar(
        tester,
        PasoNombreVista(alContinuar: (n, a) => entregas.add([n, a])),
      );
      await _escribir(tester, 'paso-nombre-nombre', 'a' * 81);
      await _escribir(tester, 'paso-nombre-apellido', 'Pérez');
      await _tocar(tester, 'paso-nombre-continuar');
      expect(find.text('Es muy largo. Usa 80 caracteres o menos.'), findsOne);
      expect(entregas, isEmpty);
      await _escribir(tester, 'paso-nombre-nombre', 'a' * 80);
      await _tocar(tester, 'paso-nombre-continuar');
      expect(entregas.single, ['a' * 80, 'Pérez']);
    });

    testWidgets('muestra los valores iniciales y entrega recortado', (
      tester,
    ) async {
      final entregas = <List<String>>[];
      await _montar(
        tester,
        PasoNombreVista(
          nombreInicial: '  Ana ',
          apellidoInicial: ' Rojas  ',
          alContinuar: (n, a) => entregas.add([n, a]),
        ),
      );
      expect(find.text('  Ana '), findsOneWidget);
      await _tocar(tester, 'paso-nombre-continuar');
      expect(entregas.single, ['Ana', 'Rojas']);
    });

    testWidgets('semántica: título como encabezado y campos con etiqueta', (
      tester,
    ) async {
      final h = tester.ensureSemantics();
      await _montar(tester, PasoNombreVista(alContinuar: (_, _) {}));
      expect(
        tester.getSemantics(find.text('¿Cómo te llamas?')),
        matchesSemantics(isHeader: true, label: '¿Cómo te llamas?'),
      );
      expect(find.bySemanticsLabel(RegExp('^Nombre')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('^Apellido')), findsWidgets);
      h.dispose();
    });

    testWidgets('anuncia los errores una vez y no en cada tecla', (
      tester,
    ) async {
      final h = tester.ensureSemantics();
      final anuncios = _interceptarAnuncios(tester);
      await _montar(tester, PasoNombreVista(alContinuar: (_, _) {}));
      expect(anuncios, isEmpty);
      await _escribir(tester, 'paso-nombre-apellido', '');
      await _confirmarTeclado(tester, TextInputAction.done);
      expect(anuncios, ['Escribe tu nombre. Escribe tu apellido.']);
      await _escribir(tester, 'paso-nombre-nombre', 'A');
      expect(anuncios.length, 2);
      expect(anuncios.last, 'Escribe tu apellido.');
      await _escribir(tester, 'paso-nombre-apellido', 'R');
      expect(anuncios.length, 2);
      expect(find.semantics.byFlag(SemanticsFlag.isLiveRegion), findsNothing);
      h.dispose();
    });

    for (final flavor in Flavor.values) {
      testWidgets('200 % sin desbordes (${flavor.name})', (tester) async {
        await _montar(
          tester,
          PasoNombreVista(alContinuar: (_, _) {}),
          flavor: flavor,
          tamano: _chico,
          escala: 2,
        );
        await _tocar(tester, 'paso-nombre-continuar');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('goldens', (tester) async {
      for (final modo in ModoVisualCampo.values) {
        for (final t in [_chico, _grande]) {
          final sufijo = '${modo.name}_${t.width.toInt()}';
          await _montar(
            tester,
            PasoNombreVista(alContinuar: (_, _) {}),
            modo: modo,
            tamano: t,
          );
          await _golden(tester, 'paso_nombre_vacio_$sufijo');
          await _escribir(tester, 'paso-nombre-apellido', '');
          await _confirmarTeclado(tester, TextInputAction.done);
          await _golden(tester, 'paso_nombre_error_$sufijo');
        }
      }
    });
  });

  group('Paso celular', () {
    test('normaliza', () {
      expect(normalizarCelularRegistro('71234567'), '+59171234567');
      expect(normalizarCelularRegistro('7123-4567'), '+59171234567');
      expect(normalizarCelularRegistro(' 712 345 67 '), '+59171234567');
      expect(normalizarCelularRegistro('+54 9 11 2345-6789'), '+5491123456789');
      expect(normalizarCelularRegistro('7123456'), isNull);
      expect(normalizarCelularRegistro('712345678'), isNull);
      expect(normalizarCelularRegistro('+1234567'), isNull);
      expect(normalizarCelularRegistro('+1234567890123456'), isNull);
      expect(normalizarCelularRegistro('abc'), isNull);
    });

    test('agrupa el celular como 7xx xx xxx y deja libre el «+»', () {
      String f(String v) => FormatoCelularBolivia.formatear(v);
      expect(f('7'), '7');
      expect(f('7123'), '712 3');
      expect(f('712345'), '712 34 5');
      expect(f('71234567'), '712 34 567');
      expect(f('7123456789'), '712 34 567');
      expect(f('7a1-2.3'), '712 3');
      expect(f('+54 11 2345-6789'), '+54 11 2345-6789');
      expect(
        normalizarCelularRegistro(f('71234567')),
        '+59171234567',
        reason: 'el valor que se envía no lleva espacios',
      );
      // El cursor queda tras el mismo dígito después de agrupar.
      final r = const FormatoCelularBolivia().formatEditUpdate(
        const TextEditingValue(text: '712 3'),
        const TextEditingValue(
          text: '712 34',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );
      expect(r.text, '712 34');
      expect(r.selection.baseOffset, 6);
    });

    testWidgets('vacío y correo incompleto dejan el botón deshabilitado', (
      tester,
    ) async {
      final envios = <String>[];
      await _montar(tester, PasoCelularVista(alEnviar: envios.add));
      // Solo el correo (ADR 0053): no hay campo de celular ni selector.
      expect(find.byKey(const Key('paso-celular-telefono')), findsNothing);
      expect(_activo(tester, 'paso-celular-enviar'), isFalse);
      await _escribir(tester, 'paso-celular-correo', 'ana@');
      expect(_activo(tester, 'paso-celular-enviar'), isFalse);
      // Confirmar desde el teclado explica qué falta.
      await _confirmarTeclado(tester, TextInputAction.done);
      expect(
        find.text('Revisa el correo: debe tener la forma nombre@dominio.com.'),
        findsOneWidget,
      );
      expect(envios, isEmpty);
    });

    testWidgets('entrega el correo sin espacios (ADR 0053)', (tester) async {
      final envios = <String>[];
      await _montar(tester, PasoCelularVista(alEnviar: envios.add));
      await _escribir(tester, 'paso-celular-correo', ' ana@example.com ');
      expect(_activo(tester, 'paso-celular-enviar'), isTrue);
      await _tocar(tester, 'paso-celular-enviar');
      expect(envios, ['ana@example.com']);
    });

    test('normaliza el correo (ADR 0049)', () {
      expect(normalizarCorreoAcceso(' ana@example.com '), 'ana@example.com');
      expect(normalizarCorreoAcceso('ana@example'), isNull);
      expect(normalizarCorreoAcceso('ana example.com'), isNull);
      expect(normalizarCorreoAcceso(''), isNull);
    });

    test('normaliza el otro contacto opcional (ADR 0087)', () {
      expect(normalizarOtroContacto(DestinoAcceso.correo, '  '), isNull);
      expect(
        normalizarOtroContacto(DestinoAcceso.correo, ' ana@example.com '),
        'ana@example.com',
      );
      expect(
        normalizarOtroContacto(DestinoAcceso.celular, '712 34 567'),
        '+59171234567',
      );
      expect(otroDestinoDe(DestinoAcceso.celular), DestinoAcceso.correo);
      expect(otroDestinoDe(DestinoAcceso.correo), DestinoAcceso.celular);
    });

    testWidgets('sin alOtroContacto no muestra el campo opcional', (
      tester,
    ) async {
      await _montar(tester, PasoCelularVista(alEnviar: (_) {}));
      expect(find.byKey(const Key('registro-otro-correo')), findsNothing);
      expect(find.byKey(const Key('registro-otro-celular')), findsNothing);
    });

    testWidgets('el celular de contacto es obligatorio y se valida', (
      tester,
    ) async {
      final envios = <String>[];
      final otros = <String?>[];
      await _montar(
        tester,
        PasoCelularVista(alEnviar: envios.add, alOtroContacto: otros.add),
      );
      // El código va al correo; el celular es el contacto, sin verificar.
      expect(find.byKey(const Key('registro-otro-celular')), findsOneWidget);
      expect(find.byKey(const Key('registro-otro-correo')), findsNothing);
      await _escribir(tester, 'paso-celular-correo', 'ana@example.com');
      // Vacío bloquea y lo dice.
      await _tocar(tester, 'paso-celular-enviar');
      expect(envios, isEmpty);
      expect(find.text('Escribe tu número de celular.'), findsOneWidget);
      // Mal escrito, no envía y lo dice.
      await _escribir(tester, 'registro-otro-celular', '7123');
      await _tocar(tester, 'paso-celular-enviar');
      expect(envios, isEmpty);
      expect(
        find.text(
          'Revisa el número: escribe los 8 dígitos o empieza con + y el '
          'código del país.',
        ),
        findsOneWidget,
      );
      // Con espacios o guiones, sin +591 y normalizado.
      await _escribir(tester, 'registro-otro-celular', '7123 45-67');
      expect(find.text('712 34 567'), findsOneWidget);
      await _tocar(tester, 'paso-celular-enviar');
      expect(envios, ['ana@example.com']);
      expect(otros, ['+59171234567']);
      // Con «+», otro país.
      await _escribir(tester, 'registro-otro-celular', '+54 11 2345-6789');
      await _tocar(tester, 'paso-celular-enviar');
      expect(otros.last, '+541123456789');
    });

    testWidgets('el paso nombre pide el otro contacto si ya se verificó', (
      tester,
    ) async {
      final otros = <String?>[];
      final nombres = <String>[];
      await _montar(
        tester,
        PasoNombreVista(
          otroContacto: DestinoAcceso.correo,
          alOtroContacto: otros.add,
          alContinuar: (n, _) => nombres.add(n),
        ),
      );
      await _escribir(tester, 'paso-nombre-nombre', 'Ana');
      await _escribir(tester, 'paso-nombre-apellido', 'Pérez');
      await _escribir(tester, 'registro-otro-correo', 'ana');
      await _tocar(tester, 'paso-nombre-continuar');
      expect(nombres, isEmpty);
      await _escribir(tester, 'registro-otro-correo', 'ana@example.com');
      await _tocar(tester, 'paso-nombre-continuar');
      expect(nombres, ['Ana']);
      expect(otros, ['ana@example.com']);
    });

    testWidgets('muestra el prefijo +591 y los valores iniciales', (
      tester,
    ) async {
      await _montar(
        tester,
        PasoCelularVista(
          alEnviar: (_) {},
          alOtroContacto: (_) {},
          telefonoInicial: 'ana@example.com',
          otroContactoInicial: '71234567',
        ),
      );
      expect(find.text('ana@example.com'), findsOneWidget);
      expect(find.text('+591'), findsOneWidget);
      expect(find.byKey(const Key('campo-prefijo-chip')), findsNothing);
      expect(find.text('Tu número de celular'), findsOneWidget);
      expect(find.byIcon(Icons.phone_android_rounded), findsOneWidget);
      expect(find.text('712 34 567'), findsOneWidget);
    });

    test('precarga un celular guardado sin el prefijo +591', () {
      expect(celularParaCampo('+59171234567'), '712 34 567');
      expect(celularParaCampo(' +591 7123 4567 '), '712 34 567');
      expect(celularParaCampo('71234567'), '712 34 567');
      expect(celularParaCampo('+5491123456789'), '+5491123456789');
      expect(celularParaCampo(''), '');
      expect(
        normalizarCelularRegistro(celularParaCampo('+59171234567')),
        '+59171234567',
        reason: 'precargar y volver a enviar da el mismo número',
      );
    });

    testWidgets('al volver precarga el correo y el celular sin el +591', (
      tester,
    ) async {
      final envios = <String>[];
      final otros = <String?>[];
      await _montar(
        tester,
        PasoCelularVista(
          alEnviar: envios.add,
          alOtroContacto: otros.add,
          telefonoInicial: 'ana@example.com',
          otroContactoInicial: '+59171234567',
        ),
      );
      expect(find.text('712 34 567'), findsOneWidget);
      expect(find.textContaining('+591712'), findsNothing);
      await _tocar(tester, 'paso-celular-enviar');
      expect(envios, ['ana@example.com']);
      expect(otros, ['+59171234567']);
    });

    testWidgets('enviando bloquea el campo y el botón', (tester) async {
      final envios = <String>[];
      await _montar(
        tester,
        PasoCelularVista(
          alEnviar: envios.add,
          alVolver: () {},
          enviando: true,
          telefonoInicial: 'ana@example.com',
        ),
      );
      expect(
        tester.widget<TextField>(_campo('paso-celular-correo')).enabled,
        isFalse,
      );
      await tester.tap(find.byKey(const Key('paso-celular-enviar')));
      await tester.pump();
      expect(envios, isEmpty);
    });

    testWidgets('muestra el error del servidor', (tester) async {
      await _montar(
        tester,
        PasoCelularVista(
          alEnviar: (_) {},
          errorDelServidor: 'Ese número no puede recibir el código.',
        ),
      );
      expect(
        find.text('Ese número no puede recibir el código.'),
        findsOneWidget,
      );
    });

    testWidgets('ya tiene cuenta ofrece iniciar sesión; atrás vuelve', (
      tester,
    ) async {
      var sesion = 0;
      var atras = 0;
      await _montar(
        tester,
        PasoCelularVista(
          alEnviar: (_) {},
          yaTieneCuenta: true,
          alIniciarSesion: () => sesion++,
          alVolver: () => atras++,
        ),
      );
      expect(find.text('Ya tienes una cuenta'), findsOneWidget);
      await _tocar(tester, 'paso-celular-iniciar-sesion');
      await _tocar(tester, 'paso-celular-atras');
      expect([sesion, atras], [1, 1]);
    });

    testWidgets('semántica: encabezado y campo con etiqueta', (tester) async {
      final h = tester.ensureSemantics();
      await _montar(tester, PasoCelularVista(alEnviar: (_) {}));
      expect(
        tester.getSemantics(find.text('¿Cuál es tu correo?')),
        matchesSemantics(isHeader: true, label: '¿Cuál es tu correo?'),
      );
      expect(find.bySemanticsLabel(RegExp('^Correo')), findsWidgets);
      h.dispose();
    });

    testWidgets('anuncia el error una vez, no en cada tecla', (tester) async {
      final h = tester.ensureSemantics();
      final anuncios = _interceptarAnuncios(tester);
      await _montar(tester, PasoCelularVista(alEnviar: (_) {}));
      expect(anuncios, isEmpty);
      await _escribir(tester, 'paso-celular-correo', '');
      await _confirmarTeclado(tester, TextInputAction.done);
      expect(anuncios, ['Escribe tu correo.']);
      await _escribir(tester, 'paso-celular-correo', 'a');
      expect(anuncios.length, 2);
      await _escribir(tester, 'paso-celular-correo', 'an');
      expect(anuncios.length, 2);
      expect(find.semantics.byFlag(SemanticsFlag.isLiveRegion), findsNothing);
      h.dispose();
    });

    for (final flavor in Flavor.values) {
      testWidgets('200 % sin desbordes (${flavor.name})', (tester) async {
        await _montar(
          tester,
          PasoCelularVista(
            alEnviar: (_) {},
            alVolver: () {},
            alIniciarSesion: () {},
            yaTieneCuenta: true,
            errorDelServidor: 'Ese número no puede recibir el código.',
          ),
          flavor: flavor,
          tamano: _chico,
          escala: 2,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('goldens', (tester) async {
      for (final modo in ModoVisualCampo.values) {
        for (final t in [_chico, _grande]) {
          final sufijo = '${modo.name}_${t.width.toInt()}';
          await _montar(
            tester,
            PasoCelularVista(alEnviar: (_) {}, alVolver: () {}),
            modo: modo,
            tamano: t,
          );
          await _golden(tester, 'paso_celular_vacio_$sufijo');
          await _escribir(tester, 'paso-celular-correo', '');
          await _confirmarTeclado(tester, TextInputAction.done);
          await _golden(tester, 'paso_celular_error_$sufijo');
          await _montar(
            tester,
            PasoCelularVista(
              alEnviar: (_) {},
              alVolver: () {},
              alIniciarSesion: () {},
              yaTieneCuenta: true,
              telefonoInicial: 'ana@example.com',
            ),
            modo: modo,
            tamano: t,
          );
          await _golden(tester, 'paso_celular_ya_tiene_cuenta_$sufijo');
        }
      }
    });
  });
}
