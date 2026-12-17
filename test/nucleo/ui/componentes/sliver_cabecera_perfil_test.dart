import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/ajustes/menu_configuracion_campo.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _avatar = Key('avatar');
const _nombre = 'Rodrigo Fernández Aguilera';
const _detalle = 'Operador · Independiente';

Widget _avatarDePrueba() => const SizedBox(key: _avatar, width: 88, height: 88);

SliverCabeceraPerfilCampo _cabecera({String nombre = _nombre}) =>
    SliverCabeceraPerfilCampo(
      avatar: _avatarDePrueba(),
      nombre: nombre,
      detalle: _detalle,
      extra: const EstrellasPerfilCampo(valor: 4.5, total: 12),
      accion: const MenuConfiguracionCampo(),
      insignia: const InsigniaCabeceraCampo(
        icono: Icons.verified_rounded,
        etiqueta: 'Aprobado',
      ),
    );

Widget _app(
  Widget cuerpo, {
  required double escala,
  ModoVisualCampo modo = ModoVisualCampo.claro,
}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  theme: AgrocomThemeCampo.construir(modo: modo),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(escala),
      padding: const EdgeInsets.only(top: 24),
    ),
    child: child!,
  ),
  home: Scaffold(body: cuerpo),
);

Future<ScrollController> _montar(
  WidgetTester tester, {
  double escala = 1,
  ModoVisualCampo modo = ModoVisualCampo.claro,
  String nombre = _nombre,
}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controlador = ScrollController();
  addTearDown(controlador.dispose);
  await tester.pumpWidget(
    _app(
      CustomScrollView(
        controller: controlador,
        slivers: [
          _cabecera(nombre: nombre),
          const SliverToBoxAdapter(child: SizedBox(height: 3000)),
        ],
      ),
      escala: escala,
      modo: modo,
    ),
  );
  return controlador;
}

Rect _banda(WidgetTester tester) => tester.getRect(
  find
      .descendant(
        of: find.byType(SliverCabeceraPerfilCampo),
        matching: find.byType(ClipRRect),
      )
      .first,
);

void main() {
  testWidgets('expandida muestra insignia, avatar, nombre, detalle y menú', (
    tester,
  ) async {
    await _montar(tester);
    expect(find.byKey(_avatar), findsOneWidget);
    expect(find.byType(InsigniaCabeceraCampo), findsOneWidget);
    expect(find.text(_nombre), findsOneWidget);
    expect(find.text(_detalle), findsOneWidget);
    expect(find.byType(EstrellasPerfilCampo), findsOneWidget);
    expect(find.byKey(const Key('perfil-menu')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('al desplazar queda una barra fija con el nombre y el menú', (
    tester,
  ) async {
    final c = await _montar(tester);
    final alto = _banda(tester).height;
    c.jumpTo(1000);
    await tester.pump();
    final barra = _banda(tester);
    // Barra de estado (24) más la barra estándar, pegada arriba.
    expect(barra.top, 0);
    expect(barra.height, 24 + kToolbarHeight);
    expect(barra.height, lessThan(alto));
    expect(find.byKey(_avatar), findsNothing);
    expect(find.byType(InsigniaCabeceraCampo), findsNothing);
    expect(find.byType(EstrellasPerfilCampo), findsNothing);
    expect(find.text(_detalle), findsNothing);
    expect(find.text(_nombre), findsOneWidget);
    final menu = tester.getRect(find.byKey(const Key('perfil-menu')));
    expect(menu.width, greaterThanOrEqualTo(48));
    expect(menu.height, greaterThanOrEqualTo(48));
    expect(menu.right, lessThanOrEqualTo(360));
    expect(tester.getRect(find.text(_nombre)).right, lessThan(menu.left));

    // Al volver arriba todo reaparece.
    c.jumpTo(0);
    await tester.pump();
    expect(find.byKey(_avatar), findsOneWidget);
    expect(find.byType(InsigniaCabeceraCampo), findsOneWidget);
    expect(_banda(tester).height, alto);
  });

  testWidgets('el avatar se desvanece de a poco con el desplazamiento', (
    tester,
  ) async {
    final c = await _montar(tester);
    double opacidad() => tester
        .widgetList<Opacity>(
          find.ancestor(
            of: find.byKey(_avatar),
            matching: find.byType(Opacity),
          ),
        )
        .first
        .opacity;
    expect(opacidad(), 1);
    c.jumpTo(40);
    await tester.pump();
    final a = opacidad();
    expect(a, lessThan(1));
    expect(a, greaterThan(0));
    c.jumpTo(80);
    await tester.pump();
    expect(opacidad(), lessThan(a));
  });

  testWidgets('el nombre es encabezado expandido y colapsado', (tester) async {
    final c = await _montar(tester);
    final semantica = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text(_nombre)),
      matchesSemantics(label: _nombre, isHeader: true),
    );
    c.jumpTo(1000);
    await tester.pump();
    expect(
      tester.getSemantics(find.text(_nombre)),
      matchesSemantics(label: _nombre, isHeader: true),
    );
    semantica.dispose();
  });

  for (final escala in [1.0, 2.0]) {
    for (final modo in ModoVisualCampo.values) {
      testWidgets('sin desbordes en ninguna altura (x$escala, ${modo.name})', (
        tester,
      ) async {
        final c = await _montar(
          tester,
          escala: escala,
          modo: modo,
          nombre: 'Rodrigo Fernández Aguilera de la Vega y Montenegro Suárez',
        );
        for (final y in <double>[
          0,
          5,
          20,
          45,
          70,
          100,
          130,
          170,
          230,
          400,
          1000,
        ]) {
          c.jumpTo(y);
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'offset $y');
        }
        expect(_banda(tester).height, 24 + kToolbarHeight);
      });
    }
  }

  for (final escala in [1.0, 2.0]) {
    testWidgets('el alto expandido coincide con el de CabeceraPerfilCampo '
        '(x$escala)', (tester) async {
      await _montar(tester, escala: escala);
      final sliver = _banda(tester).height;
      await tester.pumpWidget(
        _app(
          ListView(
            padding: EdgeInsets.zero,
            children: [
              CabeceraPerfilCampo(
                avatar: _avatarDePrueba(),
                nombre: _nombre,
                detalle: _detalle,
                extra: const EstrellasPerfilCampo(valor: 4.5, total: 12),
                accion: const MenuConfiguracionCampo(),
                insignia: const InsigniaCabeceraCampo(
                  icono: Icons.verified_rounded,
                  etiqueta: 'Aprobado',
                ),
              ),
            ],
          ),
          escala: escala,
        ),
      );
      final estatica = tester.getRect(find.byType(CabeceraPerfilCampo)).height;
      expect(sliver, moreOrLessEquals(estatica, epsilon: 1));
    });
  }

  testWidgets('la barra de estado mantiene íconos claros', (tester) async {
    final c = await _montar(tester);
    for (final y in [0.0, 1000.0]) {
      c.jumpTo(y);
      await tester.pump();
      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find
            .descendant(
              of: find.byType(SliverCabeceraPerfilCampo),
              matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            )
            .first,
      );
      expect(region.value.statusBarIconBrightness, Brightness.light);
      // Transparente: un color opaco heredado taparía la banda.
      expect(region.value.statusBarColor, Colors.transparent);
    }
  });
}
