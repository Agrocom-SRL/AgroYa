// Pantalla «Verifica tu número» (ADR 0071): verificación del teléfono de una
// cuenta existente, con la demo en memoria.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/verificar_celular_cuenta_pantalla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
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

void main() {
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
