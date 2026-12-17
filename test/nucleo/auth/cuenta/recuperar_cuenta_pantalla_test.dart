// «Recuperar tu cuenta»: estados del celular y del correo, el paso para
// agregar el correo con el código y el del celular con el SMS (repositorio en
// memoria, código 000000), y sus goldens en claro y oscuro.
//
// Regenerar: bin/tests-goldens --actualizar test/nucleo/auth/cuenta/recuperar_cuenta_pantalla_test.dart
// Los goldens solo se comparan en macOS.

import 'dart:io' show Platform;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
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

const _chico = Size(360, 640);
const _grande = Size(412, 915);
final bool _conGoldens = Platform.isMacOS;

/// Como [_montar], con densidad 2, modo y tamaño elegibles, para los goldens.
Future<void> _montarGolden(
  WidgetTester tester,
  Widget home,
  CuentaSeguridadRepositorio repo, {
  required ModoVisualCampo modo,
  required Size tamano,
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
    RepositoryProvider<CuentaSeguridadRepositorio>.value(
      value: repo,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: modo),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  // El cambio de tema anima (AnimatedTheme): se deja asentar.
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _golden(WidgetTester tester, String nombre) async {
  if (!_conGoldens) return;
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$nombre.png'),
  );
}

Future<void> _asentar(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('muestra el correo sin agregar y el celular de contacto', (
    tester,
  ) async {
    await _montar(tester, CuentaSeguridadDemo(telefonoVerificado: true));
    await _asentar(tester);
    final l10n = AppLocalizationsEs();
    expect(find.text(l10n.recuperarCuentaExplicacion), findsOneWidget);
    expect(find.text('+59171234545 · Dato de contacto'), findsOneWidget);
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

  testWidgets('el celular es solo contacto: no abre ninguna verificación', (
    tester,
  ) async {
    await _montar(tester, CuentaSeguridadDemo());
    await _asentar(tester);
    await tester.tap(find.byKey(const Key('recuperar-celular')));
    await _asentar(tester);
    expect(find.byType(VerificarContactoPantalla), findsNothing);
    expect(find.byKey(const Key('canal-correo')), findsNothing);
  });

  testWidgets('goldens', (tester) async {
    for (final modo in ModoVisualCampo.values) {
      for (final t in [_chico, _grande]) {
        final sufijo = '${modo.name}_${t.width.toInt()}';
        await _montarGolden(
          tester,
          const RecuperarCuentaPantalla(),
          CuentaSeguridadDemo(),
          modo: modo,
          tamano: t,
        );
        await _asentar(tester);
        await _golden(tester, 'recuperar_cuenta_$sufijo');
        await _montarGolden(
          tester,
          const VerificarContactoPantalla(actual: 'luis@correo.com'),
          CuentaSeguridadDemo(),
          modo: modo,
          tamano: t,
        );
        await _asentar(tester);
        await _golden(tester, 'recuperar_cuenta_correo_$sufijo');
      }
    }
  });
}
