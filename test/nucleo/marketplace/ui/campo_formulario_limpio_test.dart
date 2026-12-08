// El campo limpio de las páginas de edición del perfil: sin caja, con ícono
// a la izquierda, etiqueta flotante y solo una línea inferior. La caja se
// conserva por defecto (ingreso, registro, recuperación y verificación).

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/ui/contraste_wcag.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _montar(
  WidgetTester tester,
  Widget campo, {
  ModoVisualCampo modo = ModoVisualCampo.claro,
  Flavor flavor = Flavor.operador,
  double escala = 1,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(escala)),
        child: child!,
      ),
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: campo),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

InputDecoration _decoracion(WidgetTester tester) =>
    tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration;

PaletaCampo _paleta(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold))).extension<PaletaCampo>()!;

Color? _colorIcono(WidgetTester tester) =>
    tester.widget<Icon>(find.byIcon(Icons.person_outline_rounded)).color;

Color? _colorEtiqueta(WidgetTester tester) =>
    tester.widget<Text>(find.text('Nombre completo')).style?.color;

Widget _limpio({
  String? Function(String?)? validator,
  GlobalKey<FormState>? clave,
  bool obscureText = false,
}) {
  final campo = CampoFormularioMarketplace(
    key: const Key('campo'),
    estilo: EstiloCampo.limpio,
    icono: Icons.person_outline_rounded,
    etiqueta: 'Nombre completo',
    validator: validator,
    obscureText: obscureText,
  );
  return clave == null ? campo : Form(key: clave, child: campo);
}

void main() {
  pruebasEscala();
  testWidgets('el estilo limpio no lleva caja: solo línea inferior', (
    tester,
  ) async {
    await _montar(tester, _limpio());
    final d = _decoracion(tester);
    expect(d.filled, isFalse);
    expect(d.enabledBorder, isA<UnderlineInputBorder>());
    expect(d.focusedBorder, isA<UnderlineInputBorder>());
    expect(d.errorBorder, isA<UnderlineInputBorder>());
    expect(find.text('Nombre completo'), findsOneWidget);
  });

  testWidgets('por defecto el campo es limpio: sin caja ni relleno', (
    tester,
  ) async {
    await _montar(
      tester,
      const CampoFormularioMarketplace(etiqueta: 'Usuario'),
    );
    final d = _decoracion(tester);
    expect(d.filled, isFalse);
    expect(d.enabledBorder, isA<UnderlineInputBorder>());
  });

  testWidgets('sin foco: línea en bordeFuerte e ícono en textoSecundario', (
    tester,
  ) async {
    await _montar(tester, _limpio());
    final paleta = _paleta(tester);
    expect(
      _decoracion(tester).enabledBorder!.borderSide.color,
      paleta.bordeFuerte,
    );
    expect(_colorIcono(tester), paleta.textoSecundario);
  });

  testWidgets('en foco: línea más gruesa, ícono y etiqueta en el acento', (
    tester,
  ) async {
    await _montar(tester, _limpio());
    final paleta = _paleta(tester);
    final tema = Theme.of(
      tester.element(find.byType(Scaffold)),
    ).extension<TemaCampo>()!;
    await tester.tap(find.byType(TextFormField));
    await tester.pumpAndSettle();
    final d = _decoracion(tester);
    expect(d.focusedBorder!.borderSide.color, paleta.acentoTexto);
    expect(d.focusedBorder!.borderSide.width, tema.bordeFocoCampo);
    expect(
      d.focusedBorder!.borderSide.width,
      greaterThan(d.enabledBorder!.borderSide.width),
    );
    expect(_colorIcono(tester), paleta.acentoTexto);
    expect(_colorEtiqueta(tester), paleta.acentoTexto);
  });

  testWidgets('con error: línea, etiqueta e ícono en error', (tester) async {
    final clave = GlobalKey<FormState>();
    await _montar(
      tester,
      _limpio(validator: (_) => 'Escribe tu nombre', clave: clave),
    );
    final paleta = _paleta(tester);
    clave.currentState!.validate();
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu nombre'), findsOneWidget);
    final d = _decoracion(tester);
    expect(d.errorBorder!.borderSide.color, paleta.error);
    expect(_colorIcono(tester), paleta.error);
    expect(_colorEtiqueta(tester), paleta.error);
  });

  testWidgets('el ícono es decorativo y la etiqueta nombra al campo', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await _montar(tester, _limpio());
    expect(
      find.ancestor(
        of: find.byIcon(Icons.person_outline_rounded),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
    expect(
      tester.getSemantics(find.byType(TextFormField)).label,
      contains('Nombre completo'),
    );
    semantica.dispose();
  });

  testWidgets('el objetivo táctil mide 48 en el cliente y 56 en el operador', (
    tester,
  ) async {
    await _montar(tester, _limpio(), flavor: Flavor.cliente);
    expect(
      tester.getSize(find.byType(TextFormField)).height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.minimo),
    );
    await _montar(tester, _limpio());
    expect(
      tester.getSize(find.byType(TextFormField)).height,
      greaterThanOrEqualTo(ObjetivoTactilCampo.guantes),
    );
  });

  testWidgets('la línea empieza donde empieza el texto, no bajo el ícono', (
    tester,
  ) async {
    await _montar(tester, _limpio());
    final icono = tester.getTopRight(find.byIcon(Icons.person_outline_rounded));
    final campo = tester.getTopLeft(find.byType(TextFormField));
    expect(campo.dx, greaterThanOrEqualTo(icono.dx));
  });

  testWidgets('con texto al 200 % y etiqueta larga no desborda', (
    tester,
  ) async {
    await _montar(
      tester,
      const CampoFormularioMarketplace(
        estilo: EstiloCampo.limpio,
        icono: Icons.mail_outline_rounded,
        etiqueta: 'Correo electrónico de respaldo para recuperar el acceso',
        ayuda: 'Te enviaremos un código a este correo cuando lo necesites',
      ),
      escala: 2,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('con obscureText el ojo muestra y oculta lo escrito', (
    tester,
  ) async {
    await _montar(tester, _limpio(obscureText: true));
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });

  group('contraste del campo limpio sobre el fondo de la página', () {
    for (final modo in ModoVisualCampo.values) {
      for (final flavor in Flavor.values) {
        test('${modo.name} · ${flavor.name}', () {
          final p = AgrocomThemeCampo.construir(
            modo: modo,
            flavor: flavor,
          ).extension<PaletaCampo>()!;
          double r(Color a) => ContrasteWcag.ratio(a, p.fondo);
          expect(r(p.texto), greaterThanOrEqualTo(ContrasteWcag.aaTexto));
          expect(
            r(p.textoSecundario),
            greaterThanOrEqualTo(ContrasteWcag.aaTexto),
            reason: 'etiqueta, ayuda e ícono sin foco',
          );
          expect(
            r(p.acentoTexto),
            greaterThanOrEqualTo(ContrasteWcag.aaTexto),
            reason: 'etiqueta, ícono y línea en foco',
          );
          expect(
            r(p.error),
            greaterThanOrEqualTo(ContrasteWcag.aaTexto),
            reason: 'etiqueta, ayuda y línea con error',
          );
          expect(
            r(p.bordeFuerte),
            greaterThanOrEqualTo(ContrasteWcag.aaComponente),
            reason: 'línea sin foco',
          );
        });
      }
    }
  });
}

void _sinSolape(WidgetTester tester) {
  final etiqueta = tester.getRect(find.text('Hectáreas a fumigar'));
  final valor = tester.getRect(find.byType(EditableText));
  expect(etiqueta.bottom, lessThanOrEqualTo(valor.top));
}

void pruebasEscala() {
  testWidgets('al 200 % la etiqueta larga queda encima del valor', (
    tester,
  ) async {
    await _montar(
      tester,
      const CampoFormularioMarketplace(
        etiqueta: 'Hectáreas a fumigar',
        cifraDestacada: true,
        sufijo: 'de 85,5 ha',
      ),
      escala: 2,
    );
    expect(tester.takeException(), isNull);
    _sinSolape(tester);
  });
}
