// Portada de la app del operador: dice que es la app DE OPERADOR y lista lo que
// un operador puede hacer; las acciones quedan al alcance con guantes.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/operador/acceso/presentation/portada_operador_pantalla.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agroya/nucleo/auth/presentation/portada_acceso_pantalla.dart';

Widget _app(Widget home, {double escala = 1}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(escala)),
    child: child!,
  ),
  home: home,
);

void main() {
  testWidgets('se identifica como la app de operador y lista sus capacidades', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        PortadaAccesoPantalla(
          contenido: contenidoPortadaOperador,
          alEntrar: () {},
          alRegistrarse: () {},
        ),
      ),
    );
    expect(find.text('AgroYa'), findsOneWidget);
    expect(find.text('Operador'), findsOneWidget);
    expect(find.text('Qué puedes hacer como operador'), findsOneWidget);
    expect(find.text('Cliente'), findsNothing);
    expect(find.textContaining('Publica una solicitud'), findsNothing);
  });

  testWidgets('entrar y registrarse llaman a su acción', (tester) async {
    var entrar = 0;
    var registro = 0;
    await tester.pumpWidget(
      _app(
        PortadaAccesoPantalla(
          contenido: contenidoPortadaOperador,
          alEntrar: () => entrar++,
          alRegistrarse: () => registro++,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('portada-operador-entrar')));
    await tester.tap(find.byKey(const Key('portada-operador-registro')));
    expect(entrar, 1);
    expect(registro, 1);
  });

  testWidgets('«Qué puedes hacer como operador» abre la lista en una hoja', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        PortadaAccesoPantalla(
          contenido: contenidoPortadaOperador,
          alEntrar: () {},
          alRegistrarse: () {},
        ),
      ),
    );
    expect(
      find.textContaining('Habla con el cliente por el chat'),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('portada-operador-capacidades')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Habla con el cliente por el chat'),
      findsOneWidget,
    );
    expect(find.textContaining('Ofrece tu precio'), findsOneWidget);
  });

  testWidgets(
    'el texto va sobre la foto con su velo, sin semántica de imagen',
    (tester) async {
      await tester.pumpWidget(
        _app(
          PortadaAccesoPantalla(
            contenido: contenidoPortadaOperador,
            alEntrar: () {},
            alRegistrarse: () {},
          ),
        ),
      );
      final foto = tester.widget<Image>(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName.startsWith('assets/imagenes/'),
        ),
      );
      expect(foto.excludeFromSemantics, isTrue);
      expect(
        find.bySemanticsLabel('AgroYa, app para operadores'),
        findsOneWidget,
      );
    },
  );

  testWidgets('sin registro abierto no ofrece el alta', (tester) async {
    await tester.pumpWidget(
      _app(
        PortadaAccesoPantalla(
          contenido: contenidoPortadaOperador,
          alEntrar: () {},
        ),
      ),
    );
    expect(find.byKey(const Key('portada-operador-registro')), findsNothing);
  });

  testWidgets('los botones miden 56 dp o más', (tester) async {
    await tester.pumpWidget(
      _app(
        PortadaAccesoPantalla(
          contenido: contenidoPortadaOperador,
          alEntrar: () {},
          alRegistrarse: () {},
        ),
      ),
    );
    for (final clave in [
      'portada-operador-entrar',
      'portada-operador-registro',
      'portada-operador-capacidades',
    ]) {
      final alto = tester.getSize(find.byKey(Key(clave))).height;
      expect(alto, greaterThanOrEqualTo(ObjetivoTactilCampo.guantes));
    }
  });

  testWidgets(
    'con texto al 200 % no desborda y los botones siguen a la vista',
    (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          PortadaAccesoPantalla(
            contenido: contenidoPortadaOperador,
            alEntrar: () {},
            alRegistrarse: () {},
          ),
          escala: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('portada-operador-entrar')), findsOneWidget);
    },
  );
}
