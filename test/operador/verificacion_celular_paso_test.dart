// El paso «celular → código» compartido por las dos apps (ADR 0047), con la
// verificación demo en memoria (código válido `000000`).

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/autocompletado_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/operador/acceso/presentation/verificacion_celular_paso.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepoEspia extends VerificacionCodigoDemo {
  AppCuenta? app;

  @override
  Future<VerificacionIniciada> iniciar({
    required String telefono,
    required AppCuenta app,
  }) {
    this.app = app;
    return super.iniciar(telefono: telefono, app: app);
  }
}

Future<void> _montar(
  WidgetTester tester,
  VerificacionCodigoRepositorio repo,
  Widget home,
) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<VerificacionCodigoRepositorio>.value(value: repo),
        RepositoryProvider<AutocompletadoCodigo>.value(
          value: const AutocompletadoCodigoNulo(),
        ),
      ],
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
  await tester.pump();
}

Future<void> _pedirCodigo(WidgetTester tester, String celular) async {
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('paso-celular-telefono')),
      matching: find.byType(EditableText),
    ),
    celular,
  );
  await tester.pump();
  await tester.tap(find.byKey(const Key('paso-celular-enviar')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final (rol, app) in [
    (RolApp.operador, AppCuenta.proveedor),
    (RolApp.cliente, AppCuenta.cliente),
  ]) {
    testWidgets('${rol.name}: pide el código con su app y entrega el token', (
      tester,
    ) async {
      final repo = _RepoEspia();
      String? telefono;
      String? token;
      await _montar(
        tester,
        repo,
        VerificacionCelularPaso(
          rol: rol,
          alVolver: () {},
          alVerificado: (t, k) {
            telefono = t;
            token = k;
          },
        ),
      );
      await _pedirCodigo(tester, '70012345');
      expect(repo.app, app);
      expect(find.byKey(const Key('verificacion-codigo')), findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('campo-codigo-celular')),
          matching: find.byType(EditableText),
        ),
        VerificacionCodigoDemo.codigoValido,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(telefono, '+59170012345');
      expect(token, isNotNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }

  testWidgets('«Cambiar el número» vuelve al celular y «atrás» sale', (
    tester,
  ) async {
    var volvio = 0;
    await _montar(
      tester,
      VerificacionCodigoDemo(),
      VerificacionCelularPaso(
        rol: RolApp.operador,
        alVolver: () => volvio++,
        alVerificado: (_, _) {},
      ),
    );
    await _pedirCodigo(tester, '70012345');
    await tester.tap(find.byKey(const Key('cambiar-numero')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('verificacion-celular')), findsOneWidget);
    expect(volvio, 0);

    await tester.tap(find.byTooltip('Atrás').first);
    await tester.pump();
    expect(volvio, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('muestra el aviso sobre el título', (tester) async {
    await _montar(
      tester,
      VerificacionCodigoDemo(),
      VerificacionCelularPaso(
        rol: RolApp.operador,
        aviso: 'La verificación venció',
        alVolver: () {},
        alVerificado: (_, _) {},
      ),
    );
    expect(find.text('La verificación venció'), findsOneWidget);
  });
}
