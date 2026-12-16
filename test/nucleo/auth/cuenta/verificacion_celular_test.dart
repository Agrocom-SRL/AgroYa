// Pantalla «Verifica tu número» (ADR 0071): primer paso del registro y
// verificación de una cuenta existente, con la demo en memoria.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/verificacion_celular_registro.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/verificar_celular_cuenta_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _montar(
  WidgetTester tester,
  Widget home,
  CuentaSeguridadRepositorio repo,
) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: repo,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
}

Future<void> _pasar(WidgetTester tester, [int segundos = 1]) async {
  for (var i = 0; i < segundos * 2; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _escribirYContinuar(WidgetTester tester, String celular) async {
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('verificacion-celular')),
      matching: find.byType(TextFormField),
    ),
    celular,
  );
  await tester.tap(find.byKey(const Key('verificacion-continuar')));
  await _pasar(tester);
}

class _RepoCaido extends CuentaSeguridadDemo {
  @override
  Future<VerificacionIniciada> iniciarVerificacionRegistro(
    String telefono,
  ) async => throw const CuentaCanalNoDisponible(null);
}

void main() {
  test('normaliza el celular con el prefijo de Bolivia', () {
    expect(VerificacionCelularRegistro.normalizar('70012345'), '+59170012345');
    expect(
      VerificacionCelularRegistro.normalizar(' 700 12345 '),
      '+59170012345',
    );
    expect(
      VerificacionCelularRegistro.normalizar('+54 911 5555'),
      '+549115555',
    );
  });

  group('registro', () {
    testWidgets('pide el celular, muestra el código, abre WhatsApp y avanza '
        'solo con el token', (tester) async {
      final repo = CuentaSeguridadDemo()..consultasHastaVerificar = 2;
      Uri? abierto;
      String? telefono;
      String? token;
      await _montar(
        tester,
        VerificacionCelularRegistro(
          rol: RolApp.cliente,
          alCerrar: () {},
          abridor: (url) async {
            abierto = url;
            return true;
          },
          alVerificado: (t, k) {
            telefono = t;
            token = k;
          },
        ),
        repo,
      );
      // Valida lo escrito antes de ir al servidor.
      await tester.tap(find.byKey(const Key('verificacion-continuar')));
      await _pasar(tester);
      expect(find.text('Escribe tu número de celular'), findsOneWidget);

      await _escribirYContinuar(tester, '70012345');
      expect(find.text('Verifica tu número'), findsOneWidget);
      expect(find.byKey(const Key('verificacion-codigo')), findsOneWidget);
      expect(find.text(CuentaSeguridadDemo.codigoVerificacionDemo), findsOne);
      expect(find.textContaining('+59170012345'), findsOneWidget);
      expect(find.textContaining('El código vence en'), findsOneWidget);

      await tester.tap(find.byKey(const Key('verificacion-enviar-whatsapp')));
      await _pasar(tester);
      expect(abierto.toString(), startsWith('https://wa.me/59177316593'));
      expect(token, isNull, reason: 'aún pendiente');

      // El sondeo (cada 3 s) confirma y la pantalla entrega el token.
      await _pasar(tester, 7);
      expect(telefono, '+59170012345');
      expect(token, 'token-demo');
    });

    testWidgets('si WhatsApp no abre, avisa y deja copiar el número', (
      tester,
    ) async {
      final repo = CuentaSeguridadDemo()..consultasHastaVerificar = 99;
      await _montar(
        tester,
        VerificacionCelularRegistro(
          rol: RolApp.operador,
          alCerrar: () {},
          abridor: (_) async => false,
          alVerificado: (_, _) {},
        ),
        repo,
      );
      await _escribirYContinuar(tester, '70012345');
      await tester.tap(find.byKey(const Key('verificacion-enviar-whatsapp')));
      await _pasar(tester);
      expect(find.textContaining('No pudimos abrir WhatsApp'), findsOneWidget);
      expect(find.textContaining('+59177316593'), findsOneWidget);

      String? copiado;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (llamada) async {
          if (llamada.method == 'Clipboard.setData') {
            copiado = (llamada.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.ensureVisible(
        find.byKey(const Key('verificacion-copiar-numero')),
      );
      await tester.tap(find.byKey(const Key('verificacion-copiar-numero')));
      await _pasar(tester);
      expect(copiado, '+59177316593');
    });

    testWidgets('«Cambiar el número» vuelve al celular', (tester) async {
      await _montar(
        tester,
        VerificacionCelularRegistro(
          rol: RolApp.cliente,
          alCerrar: () {},
          alVerificado: (_, _) {},
        ),
        CuentaSeguridadDemo()..consultasHastaVerificar = 99,
      );
      await _escribirYContinuar(tester, '70012345');
      await tester.tap(find.byKey(const Key('verificacion-cambiar-numero')));
      await _pasar(tester);
      expect(find.byKey(const Key('verificacion-celular')), findsOneWidget);
    });

    testWidgets('503 muestra que WhatsApp no está disponible y deja '
        'reintentar', (tester) async {
      await _montar(
        tester,
        VerificacionCelularRegistro(
          rol: RolApp.cliente,
          alCerrar: () {},
          alVerificado: (_, _) {},
        ),
        _RepoCaido(),
      );
      await _escribirYContinuar(tester, '70012345');
      expect(
        find.textContaining('no está disponible por ahora'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('verificacion-reintentar')), findsOneWidget);
    });

    testWidgets('un aviso de verificación vencida se ve arriba', (
      tester,
    ) async {
      await _montar(
        tester,
        VerificacionCelularRegistro(
          rol: RolApp.cliente,
          aviso: 'La verificación de tu número venció.',
          alCerrar: () {},
          alVerificado: (_, _) {},
        ),
        CuentaSeguridadDemo(),
      );
      expect(find.textContaining('venció'), findsOneWidget);
    });
  });

  group('cuenta existente', () {
    testWidgets('verifica el teléfono de la cuenta con el código que envía '
        'el servidor y el botón «Listo» devuelve true', (tester) async {
      final repo = CuentaSeguridadDemo();
      bool? resultado;
      await _montar(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              key: const Key('abrir'),
              onPressed: () async =>
                  resultado = await abrirVerificarCelularCuenta(context),
              child: const Text('abrir'),
            ),
          ),
        ),
        repo,
      );
      await tester.tap(find.byKey(const Key('abrir')));
      await _pasar(tester);
      expect(find.text('Verifica tu celular'), findsOneWidget);
      await tester.tap(find.byKey(const Key('canal-whatsapp')));
      await _pasar(tester);
      await tester.enterText(
        find.byKey(const Key('campo-codigo')),
        CuentaSeguridadDemo.codigoValido,
      );
      await tester.tap(find.byKey(const Key('confirmar-codigo')).first);
      await _pasar(tester);
      expect(repo.telefonoVerificado, isTrue);
      expect(find.text('Tu teléfono quedó verificado'), findsOneWidget);
      await tester.tap(find.byKey(const Key('verificacion-listo')));
      await _pasar(tester);
      expect(resultado, isTrue);
    });
  });
}
