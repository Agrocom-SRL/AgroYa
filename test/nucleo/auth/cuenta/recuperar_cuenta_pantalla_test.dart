// «Recuperar tu cuenta»: estados del celular y del correo y el paso para
// agregar el correo con el código (repositorio en memoria, código 000000).

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/recuperar_cuenta_pantalla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _montar(
  WidgetTester tester,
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
        home: const RecuperarCuentaPantalla(),
      ),
    ),
  );
}

Future<void> _asentar(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('muestra el celular verificado y el correo sin agregar', (
    tester,
  ) async {
    await _montar(tester, CuentaSeguridadDemo(telefonoVerificado: true));
    await _asentar(tester);
    expect(
      find.text('Si pierdes acceso a uno, entras con el otro.'),
      findsOneWidget,
    );
    expect(find.text('+59171234545 · Verificado'), findsOneWidget);
    expect(find.text('Sin agregar'), findsOneWidget);
  });

  testWidgets('agrega el correo con el código y vuelve con el estado nuevo', (
    tester,
  ) async {
    final repo = CuentaSeguridadDemo(telefonoVerificado: true);
    await _montar(tester, repo);
    await _asentar(tester);
    await tester.tap(find.byKey(const Key('recuperar-correo')));
    await _asentar(tester);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('contacto-correo')),
        matching: find.byType(EditableText),
      ),
      'luis@correo.com',
    );
    await tester.tap(find.byKey(const Key('canal-correo')));
    await _asentar(tester);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('campo-codigo')),
        matching: find.byType(EditableText),
      ),
      CuentaSeguridadDemo.codigoValido,
    );
    await tester.tap(find.byKey(const Key('confirmar-codigo')).first);
    await _asentar(tester);
    expect(find.text('Tu correo quedó verificado'), findsOneWidget);
    expect(repo.correoVerificado, isTrue);

    await tester.tap(find.byKey(const Key('contacto-listo')));
    await _asentar(tester);
    expect(find.text('luis@correo.com · Verificado'), findsOneWidget);
  });

  testWidgets('un correo mal escrito no se envía', (tester) async {
    await _montar(tester, CuentaSeguridadDemo());
    await _asentar(tester);
    await tester.tap(find.byKey(const Key('recuperar-correo')));
    await _asentar(tester);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('contacto-correo')),
        matching: find.byType(EditableText),
      ),
      'luis',
    );
    await tester.tap(find.byKey(const Key('canal-correo')));
    await _asentar(tester);
    expect(find.byKey(const Key('campo-codigo')), findsNothing);
  });
}
